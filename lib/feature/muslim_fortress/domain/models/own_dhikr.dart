// Keep explicit constructor names so Hive CE preserves persisted field IDs.
// ignore_for_file: unnecessary_type_name_in_constructor

import 'package:freezed_annotation/freezed_annotation.dart';

part 'own_dhikr.freezed.dart';
part 'own_dhikr.g.dart';

/// Smallest id a user's dhikr can have. Bundled items stay below it.
const kFirstOwnDhikrId = 1000000000000;

/// Largest repeat count a user can set.
const kMaxOwnDhikrRepeat = 10000;

/// A dhikr the user wrote.
@freezed
abstract class OwnDhikr with _$OwnDhikr {
  /// Creates an [OwnDhikr].
  factory OwnDhikr({
    /// Content id, shared with counting and tasbih. Taken from the clock.
    required int id,
    required String text,
    required int repeatCount,

    /// Place in the list, lowest first.
    required int position,
    String? note,
    String? source,
  }) = _OwnDhikr;

  const OwnDhikr._();

  /// Deserializes an [OwnDhikr] from JSON.
  factory OwnDhikr.fromJson(Map<String, dynamic> json) =>
      _$OwnDhikrFromJson(json);

  /// Durable storage key.
  String get key => '$id';

  /// Whether the app can show and count this item.
  bool get isValid =>
      id >= kFirstOwnDhikrId &&
      text.trim().isNotEmpty &&
      repeatCount >= 1 &&
      repeatCount <= kMaxOwnDhikrRepeat;
}
