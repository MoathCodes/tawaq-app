import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/core/share_card/share_card_look.dart';

part 'share_look_provider.g.dart';

/// The look the person last picked, until the app closes. Null before that.
@Riverpod(keepAlive: true)
class PickedShareLook extends _$PickedShareLook {
  @override
  ShareCardLook? build() => null;

  /// Keeps [look] for the next card.
  // ignore: use_setters_to_change_properties
  void pick(ShareCardLook look) => state = look;
}
