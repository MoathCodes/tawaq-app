import 'package:hivez_flutter/hivez_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/feature/quran/domain/models/khatmah.dart';

part 'khatmahs.g.dart';

/// Hive box that holds every [Khatmah], active and completed, by its id.
const kKhatmahsBox = 'quran_khatmahs';

/// Provides the khatmah storage.
@Riverpod(keepAlive: true)
Khatmahs khatmahsSource(Ref ref) {
  final box = Box<String, Khatmah>(kKhatmahsBox);
  ref.onDispose(box.closeBox);
  return Khatmahs(box);
}

/// Stores khatmah plans. Every write is flushed before it completes.
class Khatmahs {
  /// Creates the storage over [_box].
  const new(this._box);
  final Box<String, Khatmah> _box;

  /// Every stored khatmah by id.
  Future<Map<String, Khatmah>> getAll() => _box.toMap();

  /// Adds or replaces [khatmah].
  Future<void> put(Khatmah khatmah) async {
    await _box.put(khatmah.id, khatmah);
    await _box.flushBox();
  }

  /// Removes the khatmah with [id].
  Future<void> delete(String id) async {
    await _box.delete(id);
    await _box.flushBox();
  }
}
