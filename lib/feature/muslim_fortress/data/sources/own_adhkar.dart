import 'package:hivez_flutter/hivez_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/own_dhikr.dart';

part 'own_adhkar.g.dart';

/// Hive box that holds [OwnDhikr]s by [OwnDhikr.key].
const kOwnAdhkarBox = 'own_adhkar';

/// Provides the storage of the user's own adhkar.
@Riverpod(keepAlive: true)
Box<String, OwnDhikr> ownAdhkarBox(Ref ref) {
  final box = Box<String, OwnDhikr>(kOwnAdhkarBox);
  ref.onDispose(box.closeBox);
  return box;
}

/// The only writable runtime authority for the user's own adhkar, in the order
/// the user gave them.
///
/// State changes only after the write reaches the disk.
@Riverpod(keepAlive: true)
class OwnAdhkarStore extends _$OwnAdhkarStore {
  Future<void> _writeTail = Future<void>.value();

  @override
  Future<List<OwnDhikr>> build() => _load();

  Future<List<OwnDhikr>> _load() async {
    final all = await ref.read(ownAdhkarBoxProvider).toMap();
    return List.unmodifiable(
      all.values.where((dhikr) => dhikr.isValid).toList()..sort((a, b) {
        final byPosition = a.position.compareTo(b.position);
        return byPosition != 0 ? byPosition : a.id.compareTo(b.id);
      }),
    );
  }

  /// Adds a dhikr at the end of the list and returns it.
  Future<OwnDhikr> add({
    required String text,
    required int repeatCount,
    String? note,
    String? source,
  }) => _serialize(() async {
    final all = await _load();
    final now = DateTime.now().millisecondsSinceEpoch;
    final dhikr = OwnDhikr(
      // Two in the same millisecond must not share an id.
      id: all.fold(now, (id, other) => other.id >= id ? other.id + 1 : id),
      text: text,
      repeatCount: repeatCount,
      position: all.isEmpty ? 0 : all.last.position + 1,
      note: note,
      source: source,
    );
    await _put([dhikr]);
    return dhikr;
  });

  /// Saves [dhikr] as given. Also restores one after an undo.
  Future<void> save(OwnDhikr dhikr) => _serialize(() => _put([dhikr]));

  /// Removes [dhikr].
  Future<void> remove(OwnDhikr dhikr) => _serialize(() async {
    final box = ref.read(ownAdhkarBoxProvider);
    await box.delete(dhikr.key);
    await box.flushBox();
    await _publish();
  });

  /// Moves the dhikr with [id] to [index] in the list.
  Future<void> move(int id, int index) => _serialize(() async {
    final all = [...await _load()];
    final from = all.indexWhere((dhikr) => dhikr.id == id);
    if (from < 0) return;
    final moved = all.removeAt(from);
    all.insert(index.clamp(0, all.length), moved);
    await _put([
      for (final (position, dhikr) in all.indexed)
        if (dhikr.position != position) dhikr.copyWith(position: position),
    ]);
  });

  Future<void> _put(List<OwnDhikr> changed) async {
    final box = ref.read(ownAdhkarBoxProvider);
    await box.putAll({for (final dhikr in changed) dhikr.key: dhikr});
    await box.flushBox();
    await _publish();
  }

  Future<void> _publish() async {
    final next = await _load();
    if (ref.mounted) state = AsyncData(next);
  }

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final next = _writeTail.then((_) => operation());
    _writeTail = next.then<void>((_) {}, onError: (_, _) {});
    return next;
  }
}
