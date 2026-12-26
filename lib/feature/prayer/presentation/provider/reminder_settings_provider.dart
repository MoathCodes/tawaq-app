import 'package:riverpod_annotation/experimental/json_persist.dart';
import 'package:riverpod_annotation/experimental/persist.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/storage/settings_storage.dart';
import 'package:tawaq/feature/prayer/domain/reminders/reminder_settings.dart';

part 'reminder_settings_provider.g.dart';

/// Persisted choice of quiet reminders.
@Riverpod(keepAlive: true)
@JsonPersist()
class ReminderSettingsNotifier extends _$ReminderSettingsNotifier {
  @override
  Future<ReminderSettings> build() async {
    try {
      await persist(
        ref.watch(settingsStorageProvider.future),
        options: const StorageOptions(
          cacheTime: StorageCacheTime.unsafe_forever,
        ),
      ).future;
    } on Object catch (error, stack) {
      ref
          .read(loggerProvider)
          .e(
            '[ReminderSettingsNotifier] hydrate failed; using defaults',
            error: error,
            stackTrace: stack,
          );
    }
    return state.value ?? ReminderSettings.defaults();
  }

  /// Saves the settings [change] returns.
  void change(ReminderSettings Function(ReminderSettings) change) {
    final current = state.value;
    if (current == null) return;
    final next = change(current);
    if (next != current) state = AsyncData(next);
  }
}
