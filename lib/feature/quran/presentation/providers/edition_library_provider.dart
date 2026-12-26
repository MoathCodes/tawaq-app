import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/storage/app_storage_paths.dart';
import 'package:tawaq/feature/quran/data/editions/edition_downloader.dart';
import 'package:tawaq/feature/quran/data/editions/edition_pack.dart';
import 'package:tawaq/feature/quran/data/editions/edition_store.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_editions.dart';

part 'edition_library_provider.g.dart';

/// The one owner of edition files for the app's lifetime.
@Riverpod(keepAlive: true)
EditionStore editionStore(Ref ref) {
  final store = EditionStore(
    downloads: () async => (await AppStoragePaths.resolve()).editions,
    bundledFallback: () async => (await AppStoragePaths.resolve()).bundledQuran,
  );
  ref.onDispose(store.dispose);
  return store;
}

/// Fetches editions from their publishers.
@Riverpod(keepAlive: true)
EditionDownloader editionDownloader(Ref ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return EditionDownloader(
    client: client,
    store: ref.watch(editionStoreProvider),
  );
}

/// What is happening to one edition right now.
@immutable
sealed class EditionTransfer {
  const new();
}

/// The file is arriving, or being prepared once [progress] is null.
class EditionTransferRunning extends EditionTransfer {
  /// Creates a running transfer.
  const new(this.progress);

  /// Share downloaded, from 0 to 1.
  final double? progress;
}

/// The last attempt failed; the reader can try again.
class EditionTransferFailed extends EditionTransfer {
  /// Creates a failed transfer.
  const new(this.failure);

  final EditionDownloadFailure failure;
}

/// Downloaded editions and the transfers in progress.
@immutable
class EditionLibraryState {
  /// Creates a library state.
  const new({
    this.installed = const {},
    this.transfers = const {},
    this.updates = const {},
    this.withdrawn = const {},
  });

  /// Downloaded editions by id. Bundled editions appear here only when a newer
  /// version was downloaded over them.
  final Map<String, InstalledEdition> installed;

  /// Running and failed transfers by id.
  final Map<String, EditionTransfer> transfers;

  /// Newer versions found by the last check, by id.
  final Map<String, String> updates;

  /// Downloaded editions their publisher has since taken down.
  final Set<String> withdrawn;

  /// Whether [edition] can be read now.
  bool isAvailable(QuranEdition edition) =>
      edition.isBundled || installed.containsKey(edition.id);

  /// Returns a changed copy.
  EditionLibraryState copyWith({
    Map<String, InstalledEdition>? installed,
    Map<String, EditionTransfer>? transfers,
    Map<String, String>? updates,
    Set<String>? withdrawn,
  }) => EditionLibraryState(
    installed: installed ?? this.installed,
    transfers: transfers ?? this.transfers,
    updates: updates ?? this.updates,
    withdrawn: withdrawn ?? this.withdrawn,
  );
}

/// Downloads, updates and deletes tafsirs and translations.
///
/// Kept alive so a download goes on while the reader does something else.
@Riverpod(keepAlive: true)
class EditionLibrary extends _$EditionLibrary {
  final _running = <String, StreamSubscription<double?>>{};
  final _removing = <String>{};

  @override
  Future<EditionLibraryState> build() async {
    ref.onDispose(() {
      for (final subscription in _running.values) {
        unawaited(subscription.cancel());
      }
      _running.clear();
    });
    final store = ref.watch(editionStoreProvider);
    await store.clearStaging();
    return EditionLibraryState(installed: await store.installed());
  }

  void _update(EditionLibraryState Function(EditionLibraryState) change) {
    final current = state.value;
    if (current == null || !ref.mounted) return;
    state = AsyncData(change(current));
  }

  void _setTransfer(String id, EditionTransfer? transfer) => _update((s) {
    final transfers = {...s.transfers}..remove(id);
    if (transfer != null) transfers[id] = transfer;
    return s.copyWith(transfers: transfers);
  });

  /// Downloads [edition], or its newest version when it is already here.
  void download(QuranEdition edition) {
    final id = edition.id;
    if (_running.containsKey(id) || _removing.contains(id)) return;
    if (!state.hasValue) return;
    _setTransfer(id, const EditionTransferRunning(0));
    _running[id] = ref
        .read(editionDownloaderProvider)
        .download(edition)
        .listen(
          (progress) => _setTransfer(id, EditionTransferRunning(progress)),
          onError: (Object error, StackTrace stackTrace) {
            _running.remove(id);
            ref
                .read(loggerProvider)
                .w('Edition $id failed', error: error, stackTrace: stackTrace);
            _setTransfer(
              id,
              EditionTransferFailed(
                error is EditionDownloadException
                    ? error.failure
                    : EditionDownloadFailure.unavailable,
              ),
            );
          },
          onDone: () => unawaited(_finished(id)),
          cancelOnError: true,
        );
  }

  Future<void> _finished(String id) async {
    // Also runs after a cancelled download that could not stop in time.
    if (_running.remove(id) == null) return;
    final installed = await ref.read(editionStoreProvider).installed();
    _setTransfer(id, null);
    _update(
      (s) =>
          s.copyWith(installed: installed, updates: {...s.updates}..remove(id)),
    );
  }

  /// Stops a running download, or dismisses a failed one.
  void cancel(QuranEdition edition) {
    if (_removing.contains(edition.id)) return;
    unawaited(_stop(edition.id));
    _setTransfer(edition.id, null);
  }

  /// Completes once the download of [id] can no longer install anything.
  Future<void> _stop(String id) async {
    try {
      await _running.remove(id)?.cancel();
    } on EditionDownloadException {
      // It failed while it was being stopped.
    }
  }

  /// Deletes the downloaded copy of [edition], and stops its running update.
  ///
  /// The update shows as running until the copy is gone, and no other starts.
  Future<void> remove(QuranEdition edition) async {
    final id = edition.id;
    if (!_removing.add(id)) return;
    try {
      await _stop(id);
      final store = ref.read(editionStoreProvider);
      await store.remove(id);
      final installed = await store.installed();
      _update(
        (s) => s.copyWith(
          installed: installed,
          updates: {...s.updates}..remove(id),
          withdrawn: {...s.withdrawn}..remove(id),
        ),
      );
    } finally {
      _removing.remove(id);
      _setTransfer(id, null);
    }
  }

  /// Asks the publishers whether anything readable here has a newer version.
  ///
  /// Throws an [EditionDownloadException] when they cannot be reached.
  Future<void> checkForUpdates() async {
    final current = await future;
    final editions = [
      for (final edition in [
        ...QuranEditions.tafsirs,
        ...QuranEditions.translations,
      ])
        if (edition.canDownload && current.isAvailable(edition)) edition,
    ];
    final releases = await ref
        .read(editionDownloaderProvider)
        .releases(editions);
    final store = ref.read(editionStoreProvider);
    final updates = <String, String>{};
    final withdrawn = <String>{};
    for (final edition in editions) {
      final release = releases[edition.id];
      if (release == null) {
        if (current.installed.containsKey(edition.id)) {
          withdrawn.add(edition.id);
        }
      } else if (release.version != await store.version(edition)) {
        updates[edition.id] = release.version;
      }
    }
    _update((s) => s.copyWith(updates: updates, withdrawn: withdrawn));
  }
}

/// The version of [edition] the reader sees now.
///
/// Null when the edition has not been downloaded.
@riverpod
Future<String?> editionVersion(Ref ref, QuranEdition edition) async {
  final downloaded = await ref.watch(
    editionLibraryProvider.selectAsync((s) => s.installed[edition.id]?.version),
  );
  if (downloaded != null || !edition.isBundled) return downloaded;
  return ref.read(editionStoreProvider).version(edition);
}

/// The passages of [edition] for one ayah, re-read when the edition changes.
///
/// Null when the edition has not been downloaded.
@riverpod
Future<List<EditionPassage>?> editionPassages(
  Ref ref,
  QuranEdition edition,
  int sura,
  int aya,
) async {
  final revision = await ref.watch(
    editionLibraryProvider.selectAsync((s) => s.installed[edition.id]?.version),
  );
  if (revision == null && !edition.isBundled) return null;
  return ref.read(editionStoreProvider).read(edition, sura, aya);
}
