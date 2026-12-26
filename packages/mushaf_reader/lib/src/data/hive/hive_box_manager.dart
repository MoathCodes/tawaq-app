import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hive_ce_flutter/adapters.dart';
import 'package:mushaf_reader/src/data/hive/hive_adapters.dart';
import 'package:mushaf_reader/src/data/models/ayah.dart';
import 'package:mushaf_reader/src/data/models/hizb.dart';
import 'package:mushaf_reader/src/data/models/juz.dart';
import 'package:mushaf_reader/src/data/models/page_layouts.dart';
import 'package:mushaf_reader/src/data/models/surah.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Manages Hive box initialization and access.
///
/// This manager:
/// - Copies pre-populated Hive boxes from assets to the app directory
/// - Registers all required type adapters
/// - Provides typed accessors to open boxes
///
/// ## Usage
///
/// Prefer initializing via [MushafReaderLibrary.ensureInitialized] so apps can
/// pass an application-specific [storageDirectory]. Direct use:
///
/// ```dart
/// final manager = HiveBoxManager.acquire();
/// await manager.init();
///
/// final surahs = manager.surahsBox;
/// final ayahs = manager.ayahsBox; // LazyBox for memory efficiency
///
/// manager.dispose();
/// ```
///
/// [storageDirectory] is fixed on the first successful [init] call. Later
/// calls with a different value throw [StateError].
class HiveBoxManager {
  /// Singleton instance.
  static HiveBoxManager? _instance;

  /// Reference count for automatic cleanup.
  static int _refCount = 0;

  /// Completer to handle concurrent initialization requests.
  Completer<void>? _initCompleter;

  /// Whether [init] has completed successfully.
  bool _initialized = false;

  /// [storageDirectory] passed to the first successful [init], if any.
  String? _configuredStoragePath;

  /// The directory where Hive stores its boxes.
  late String _hivePath;

  // Opened boxes
  Box<Surah>? _surahsBox;

  LazyBox<Ayah>? _ayahsBox;

  Box<String>? _searchIndexBox;

  Completer<Box<String>>? _searchIndexOpenCompleter;

  Box<Juz>? _juzsBox;
  Box<Hizb>? _hizbsBox;
  Box<PageLayouts>? _pageLayoutsBox;
  Box<String>? _metadataBox;

  /// Layout rows grouped by page number (built once at init).
  final Map<int, List<PageLayouts>> _layoutsByPage = {};

  /// Whether boxes have been opened via [init].
  bool get isInitialized => _initialized;

  /// Whether the final owner released this manager during initialization.
  bool _disposeRequested = false;

  /// [storageDirectory] from the first successful [init], if any.
  String? get configuredStoragePath => _configuredStoragePath;

  /// Current reference count (for tests).
  @visibleForTesting
  static int get refCount => _refCount;

  /// The shared singleton (does not change [refCount]).
  static HiveBoxManager get instance {
    return _instance ??= HiveBoxManager._internal();
  }

  /// Returns [instance] and increments [refCount] for ownership.
  ///
  /// Pair each [acquire] with [dispose] on the returned instance.
  static HiveBoxManager acquire() {
    final manager = instance;
    _refCount++;
    manager._disposeRequested = false;
    return manager;
  }

  /// Returns the singleton without changing [refCount].
  ///
  /// Prefer [acquire] when this manager is owned for its lifetime.
  factory HiveBoxManager() => instance;

  HiveBoxManager._internal();

  /// The ayahs lazy box (6236 ayahs keyed by ID).
  ///
  /// Uses LazyBox to avoid loading all ayahs into memory.
  LazyBox<Ayah> get ayahsBox {
    _ensureInitialized();
    return _ayahsBox!;
  }

  /// Opens the pre-normalized ayah search box (6236 entries keyed by ayah ID).
  ///
  /// Value format: `"surahNumber|normalizedText"`. Deferred until first search
  /// or [ensureSearchIndexBoxOpen] so readers that never search pay no RAM cost.
  Future<Box<String>> ensureSearchIndexBoxOpen() async {
    _ensureInitialized();

    if (_searchIndexBox != null) return _searchIndexBox!;
    if (_searchIndexOpenCompleter != null) {
      return _searchIndexOpenCompleter!.future;
    }

    _searchIndexOpenCompleter = Completer<Box<String>>();

    try {
      _searchIndexBox = await _openComplete(
        'search_index',
        6236,
        () => Hive.openBox<String>('search_index', path: _hivePath),
      );
      _searchIndexOpenCompleter!.complete(_searchIndexBox!);
      return _searchIndexBox!;
    } catch (e, st) {
      _searchIndexOpenCompleter!.completeError(e, st);
      _searchIndexOpenCompleter = null;
      rethrow;
    }
  }

  /// The juzs box (30 juzs keyed by number).
  Box<Juz> get juzsBox {
    _ensureInitialized();
    return _juzsBox!;
  }

  /// The hizbs box (60 hizbs keyed by number).
  Box<Hizb> get hizbsBox {
    _ensureInitialized();
    return _hizbsBox!;
  }

  /// The metadata box (key-value string data).
  Box<String> get metadataBox {
    _ensureInitialized();
    return _metadataBox!;
  }

  /// The page layouts box.
  ///
  /// PageLayouts are stored with compound keys: "page_index" (e.g., "1_0").
  /// Use [getLayoutsForPage] to retrieve all layouts for a specific page.
  Box<PageLayouts> get pageLayoutsBox {
    _ensureInitialized();
    return _pageLayoutsBox!;
  }

  /// The surahs box (114 surahs keyed by number).
  Box<Surah> get surahsBox {
    _ensureInitialized();
    return _surahsBox!;
  }

  /// Forcefully closes all boxes.
  void closeAll() {
    if (_initCompleter != null && !_initialized) {
      _disposeRequested = true;
      return;
    }
    _closeAndReset();
  }

  /// Disposes of the manager and closes all boxes.
  ///
  /// Uses reference counting - only closes when all references are released.
  void dispose() {
    if (_refCount <= 0) return;

    _refCount--;

    if (_refCount <= 0) {
      if (_initCompleter != null && !_initialized) {
        _disposeRequested = true;
        return;
      }
      _closeAndReset();
    }
  }

  /// Gets all PageLayouts for a specific page number.
  ///
  /// Uses an in-memory index built at [init] — O(1) per page instead of
  /// scanning every key in the layouts box.
  List<PageLayouts> getLayoutsForPage(int page) {
    _ensureInitialized();
    final layouts = _layoutsByPage[page];
    if (layouts == null || layouts.isEmpty) return const [];
    return layouts;
  }

  /// Initializes Hive and opens all boxes.
  ///
  /// This copies the pre-populated boxes from assets on first run,
  /// registers adapters, and opens all required boxes.
  ///
  /// [storageDirectory] - Directory where these Hive boxes are stored. When
  /// omitted, boxes use `<application-support>/mushaf_reader/`.
  ///
  /// [storageDirectory] is only applied on the first successful init.
  /// Subsequent calls must pass the same value (or both omit it) or a
  /// [StateError] is thrown.
  ///
  /// Safe to call multiple times concurrently — all callers await the same
  /// initialization future.
  Future<void> init({Directory? storageDirectory}) async {
    final requestedPath = storageDirectory?.absolute.path;
    if (_initialized) {
      _assertMatchingStoragePath(requestedPath);
      return;
    }
    if (_initCompleter != null) {
      _assertMatchingStoragePath(requestedPath);
      return _initCompleter!.future;
    }

    _assertMatchingStoragePath(requestedPath);
    _configuredStoragePath = requestedPath;
    final initCompleter = Completer<void>();
    _initCompleter = initCompleter;
    // The initiating caller receives the rethrow below. Observe the shared
    // future even when no concurrent caller awaits it, without changing the
    // error delivered to callers that do await that original future.
    initCompleter.future.ignore();

    try {
      // Keep package boxes independent of the host's global Hive directory.
      final appDir =
          storageDirectory ??
          Directory(
            p.join(
              (await getApplicationSupportDirectory()).path,
              'mushaf_reader',
            ),
          );
      _hivePath = appDir.absolute.path;

      // Ensure the directory exists
      await Directory(_hivePath).create(recursive: true);

      // Register all adapters
      void registerIfAbsent<T>(TypeAdapter<T> adapter) {
        if (!Hive.isAdapterRegistered(adapter.typeId)) {
          Hive.registerAdapter<T>(adapter);
        }
      }

      registerIfAbsent(AyahAdapter());
      registerIfAbsent(HizbAdapter());
      registerIfAbsent(JuzAdapter());
      registerIfAbsent(PageLayoutsAdapter());
      registerIfAbsent(RevelationTypeAdapter());
      registerIfAbsent(SurahAdapter());

      // Copy pre-populated boxes from assets if needed
      await _copyBoxesFromAssets();

      // Open core boxes (search_index opens on demand via [ensureSearchIndexBoxOpen])
      _surahsBox = await _openComplete(
        'surahs',
        114,
        () => Hive.openBox<Surah>('surahs', path: _hivePath),
      );
      _ayahsBox = await _openComplete(
        'ayahs',
        6236,
        () => Hive.openLazyBox<Ayah>('ayahs', path: _hivePath),
      );
      _juzsBox = await _openComplete(
        'juzs',
        30,
        () => Hive.openBox<Juz>('juzs', path: _hivePath),
      );
      _hizbsBox = await _openComplete(
        'hizbs',
        60,
        () => Hive.openBox<Hizb>('hizbs', path: _hivePath),
      );
      _pageLayoutsBox = await _openComplete(
        'pagelayouts',
        6236,
        () => Hive.openBox<PageLayouts>('pagelayouts', path: _hivePath),
      );
      _metadataBox = await Hive.openBox<String>('metadata', path: _hivePath);

      _buildLayoutsByPageIndex();

      _initialized = true;
      initCompleter.complete();
      if (_disposeRequested) _closeAndReset();
    } catch (e, st) {
      _configuredStoragePath = null;
      if (!initCompleter.isCompleted) {
        initCompleter.completeError(e, st);
      }
      _closeAndReset();
      rethrow;
    }
  }

  void _assertMatchingStoragePath(String? storagePath) {
    if (!_initialized && _initCompleter == null) return;
    if (storagePath == _configuredStoragePath) return;
    throw StateError(
      'HiveBoxManager already initialized with '
      'storageDirectory=${_configuredStoragePath == null ? 'null' : '"$_configuredStoragePath"'}; '
      'cannot re-init with '
      'storageDirectory=${storagePath == null ? 'null' : '"$storagePath"'}',
    );
  }

  void _buildLayoutsByPageIndex() {
    _layoutsByPage.clear();
    for (final key in _pageLayoutsBox!.keys) {
      final layout = _pageLayoutsBox!.get(key);
      if (layout == null) continue;
      (_layoutsByPage[layout.page] ??= []).add(layout);
    }
  }

  /// Internal method to close and reset.
  void _closeAndReset() {
    _surahsBox?.close();
    _ayahsBox?.close();
    _searchIndexBox?.close();
    _juzsBox?.close();
    _hizbsBox?.close();
    _pageLayoutsBox?.close();
    _metadataBox?.close();

    _surahsBox = null;
    _ayahsBox = null;
    _searchIndexBox = null;
    _searchIndexOpenCompleter = null;
    _juzsBox = null;
    _hizbsBox = null;
    _pageLayoutsBox = null;
    _metadataBox = null;
    _layoutsByPage.clear();

    _initialized = false;
    _configuredStoragePath = null;
    _initCompleter = null;
    _disposeRequested = false;
    _instance = null;
    _refCount = 0;
  }

  /// Copies pre-populated Hive boxes from assets to the app directory.
  ///
  /// Uses manifest.json (containing MD5 hashes) to detect which boxes
  /// need to be updated. This is fast at runtime since it only compares
  /// pre-computed hashes, not file contents.
  Future<void> _copyBoxesFromAssets() async {
    // On web, we can't copy files - Hive CE uses IndexedDB
    if (kIsWeb) return;

    const boxNames = [
      'surahs',
      'ayahs',
      'search_index',
      'juzs',
      'hizbs',
      'pagelayouts',
      'metadata',
    ];

    // Load asset manifest (pre-computed MD5 hashes)
    Map<String, dynamic> assetManifest;
    try {
      final manifestJson = await rootBundle.loadString(
        'packages/mushaf_reader/assets/hive/manifest.json',
      );
      assetManifest = json.decode(manifestJson) as Map<String, dynamic>;
    } catch (e) {
      // No manifest = copy all boxes (first run or legacy install)
      debugPrint('No manifest found, copying all boxes...');
      for (final name in boxNames) {
        await _copyBoxFromAssets(name);
      }
      return;
    }

    // Load local manifest (hashes of currently installed boxes)
    final localManifestPath = p.join(_hivePath, 'manifest.json');
    final localManifestFile = File(localManifestPath);
    Map<String, dynamic> localManifest = {};
    if (localManifestFile.existsSync()) {
      try {
        localManifest = json.decode(
          localManifestFile.readAsStringSync(),
        ) as Map<String, dynamic>;
      } catch (_) {
        // Corrupted manifest, will re-copy all
      }
    }

    // Compare hashes and copy only changed boxes
    var needsUpdate = false;
    for (final name in boxNames) {
      final hiveFile = '$name.hive';
      final assetHash = assetManifest[hiveFile];
      final localHash = localManifest[hiveFile];

      if (assetHash == null) continue;
      if (assetHash == localHash &&
          File(p.join(_hivePath, hiveFile)).existsSync())
        continue;

      debugPrint('$hiveFile changed, copying...');
      await _copyBoxFromAssets(name);
      localManifest[hiveFile] = assetHash;
      needsUpdate = true;
    }

    if (needsUpdate || !localManifestFile.existsSync()) {
      await localManifestFile.writeAsString(json.encode(localManifest));
    }
  }

  /// Opens a bundled box and restores it from assets unless it holds all
  /// [length] records.
  ///
  /// Hive answers a damaged file by dropping everything after the damage and
  /// opening what is left, which would silently show a Quran with missing
  /// verses.
  Future<B> _openComplete<B extends BoxBase<dynamic>>(
    String name,
    int length,
    Future<B> Function() open,
  ) async {
    try {
      final box = await open();
      if (box.length == length || kIsWeb) return box;
      debugPrint('$name.hive holds ${box.length} of $length, restoring it');
      await box.close();
    } on Object catch (error) {
      debugPrint('$name.hive could not be opened, restoring it: $error');
    }
    await _copyBoxFromAssets(name);
    final box = await open();
    if (box.length == length) return box;
    final found = box.length;
    await box.close();
    throw StateError('$name.hive holds $found of $length records');
  }

  /// Copies a single box file from assets.
  Future<void> _copyBoxFromAssets(String boxName) async {
    final destPath = p.join(_hivePath, '$boxName.hive');
    final destFile = File(destPath);

    try {
      final assetPath = 'packages/mushaf_reader/assets/hive/$boxName.hive';
      final data = await rootBundle.load(assetPath);
      final assetBytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      await destFile.writeAsBytes(assetBytes, flush: true);
    } catch (e, st) {
      final message = 'Failed to copy $boxName.hive from assets: $e';
      debugPrint('HiveBoxManager: $message');
      Error.throwWithStackTrace(StateError(message), st);
    }
  }

  void _ensureInitialized() {
    if (!_initialized) {
      throw StateError(
        'HiveBoxManager not initialized. Call '
        'MushafReaderLibrary.ensureInitialized() or init() first.',
      );
    }
  }
}
