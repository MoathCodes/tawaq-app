import 'package:hivez_flutter/hivez_flutter.dart';
import 'package:tawaq/feature/backup/domain/backup_section.dart';

/// Adds the incoming items whose keys are not stored yet.
BackupItems keepCurrentAndAddMissing(
  BackupItems current,
  BackupItems incoming,
) => {...incoming, ...current};

/// A [BackupSection] over one Hive box.
class BoxBackupSection<K, V> implements BackupSection {
  /// Creates a [BoxBackupSection].
  const new({
    required this.id,
    required this._box,
    required this._keyFromWire,
    required this._encode,
    required this._decode,
    required this._refresh,
    this._merge = keepCurrentAndAddMissing,
  });

  @override
  final BackupSectionId id;

  final Box<K, V> _box;

  /// Reads a durable key back. Throws [FormatException] for impossible keys.
  final K Function(String) _keyFromWire;
  final Object? Function(V) _encode;

  /// Reads a value back. Throws for anything the app could not have written.
  final V Function(K key, Object? json) _decode;
  final BackupItems Function(BackupItems current, BackupItems incoming) _merge;
  final Future<void> Function() _refresh;

  @override
  Future<BackupItems> read() async => {
    for (final entry in (await _box.toMap()).entries)
      '${entry.key}': _encode(entry.value),
  };

  Map<K, V> _decodeAll(BackupItems items) => {
    for (final entry in items.entries)
      if (_keyFromWire(entry.key) case final key)
        key: _decode(key, entry.value),
  };

  @override
  void validate(BackupItems items) => _decodeAll(items);

  @override
  BackupItems merge(BackupItems current, BackupItems incoming) =>
      _merge(current, incoming);

  @override
  Future<void> write(BackupItems items) async {
    final next = _decodeAll(items);
    final stale = (await _box.getAllKeys())
        .where((key) => !next.containsKey(key))
        .toList();
    // Write before deleting, so a crash in between loses nothing.
    await _box.putAll(next);
    await _box.deleteAll(stale);
    await _box.flushBox();
  }

  @override
  Future<void> refresh() => _refresh();
}

/// Parses an integer durable key within [min]..[max].
int Function(String) intKeyBetween(int min, int max) => (wire) {
  final key = int.tryParse(wire);
  if (key == null || key < min || key > max || '$key' != wire) {
    throw FormatException('Key out of range', wire);
  }
  return key;
};
