import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Where a [JumpItem] belongs in the list.
enum JumpGroup {
  /// Places and verses of the Quran.
  quran,

  /// Chapters and supplications.
  adhkar,

  /// Pages of the app and tabs of its settings.
  pages,

  /// Things done on the spot.
  actions,

  /// A search that goes out to the hadith service.
  hadith,
}

/// What choosing a [JumpItem] works with. The box is closed by then.
typedef JumpTarget = ({GoRouter router, ProviderContainer container});

/// One row of the jump box.
@immutable
class JumpItem {
  /// Creates a row.
  const new({
    required this.id,
    required this.group,
    required this.icon,
    required this.title,
    required this.open,
    this.detail,
    this.arabicText,
  });

  /// Stable identity, for keys.
  final String id;

  /// Heading the row sits under.
  final JumpGroup group;

  /// Leading icon.
  final IconData icon;

  /// What it is.
  final String title;

  /// Where it is, at the end of the row.
  final String? detail;

  /// Verse or dhikr shown under [title], exactly as its book has it.
  final String? arabicText;

  /// Goes there.
  final void Function(JumpTarget target) open;
}
