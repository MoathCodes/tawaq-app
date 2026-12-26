import 'package:freezed_annotation/freezed_annotation.dart';

part 'reminder_settings.freezed.dart';
part 'reminder_settings.g.dart';

/// Minutes before the adhan that a reminder can be set to. 0 turns it off.
const kBeforeAdhanChoices = [0, 5, 10, 15, 20, 30];

int _beforeAdhanFromJson(Object? value) =>
    kBeforeAdhanChoices.contains(value) ? value! as int : 0;

/// Which quiet reminders the user asked for. All start off.
@freezed
abstract class ReminderSettings with _$ReminderSettings {
  /// Creates reminder settings.
  const factory ReminderSettings({
    /// Minutes before each of the five adhans, from [kBeforeAdhanChoices].
    @Default(0) @JsonKey(fromJson: _beforeAdhanFromJson) int beforeAdhanMinutes,
    @Default(false) bool morningAdhkar,
    @Default(false) bool eveningAdhkar,
    @Default(false) bool fridayKahf,
    @Default(false) bool fastMondayThursday,
    @Default(false) bool fastWhiteDays,

    /// 9 and 10 Muharram.
    @Default(false) bool fastAshura,
    @Default(false) bool fastArafah,
  }) = _ReminderSettings;

  const ReminderSettings._();

  factory ReminderSettings.fromJson(Map<String, dynamic> json) =>
      _$ReminderSettingsFromJson(json);

  /// Everything off.
  factory ReminderSettings.defaults() => const ReminderSettings();
}
