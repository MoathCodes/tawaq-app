import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tawaq/app/desktop/app_icon_sync_provider.dart';
import 'package:tawaq/core/audio/audio_player_provider.dart';
import 'package:tawaq/core/audio/audio_service.dart';
import 'package:tawaq/theme/app_icon.dart';

class _Audio extends Mock implements TawaqAudioService {}

final _choice = NotifierProvider<_Choice, AppIcon>(_Choice.new);

class _Choice extends Notifier<AppIcon> {
  @override
  AppIcon build() => AppIcon.manuscriptLight;
  void pick(AppIcon icon) => state = icon;
}

void main() {
  test(
    'the icon outside the app starts right and ends on the last pick',
    () async {
      final audio = _Audio();
      when(() => audio.showArtwork(any())).thenAnswer((_) async {});
      final shown = <AppIcon>[];
      var gate = Completer<void>();
      final container = ProviderContainer(
        overrides: [
          appIconProvider.overrideWith((ref) => ref.watch(_choice)),
          tawaqAudioServiceProvider.overrideWithValue(audio),
          desktopAppIconProvider.overrideWithValue((icon) async {
            shown.add(icon);
            await gate.future;
            if (icon == AppIcon.sageDark) throw StateError('no such window');
          }),
        ],
      );
      addTearDown(container.dispose);
      container.listen(appIconSyncProvider, (_, _) {});
      expect(shown, [AppIcon.manuscriptLight]);

      // Two quick changes while the first is still being shown.
      for (final icon in [AppIcon.neutralDark, AppIcon.sageDark]) {
        container.read(_choice.notifier).pick(icon);
        await container.pump();
      }
      expect(shown, hasLength(1));
      gate.complete();
      await pumpEventQueue();
      expect(shown, [AppIcon.manuscriptLight, AppIcon.sageDark]);

      // A failure does not stop the next change.
      gate = Completer<void>()..complete();
      container.read(_choice.notifier).pick(AppIcon.neutralLight);
      await container.pump();
      await pumpEventQueue();
      expect(shown.last, AppIcon.neutralLight);
      verify(() => audio.showArtwork(AppIcon.neutralLight.picture(512)));
    },
  );
}
