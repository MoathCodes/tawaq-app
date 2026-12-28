import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/app/jump/jump_item.dart';
import 'package:tawaq/app/jump/jump_items.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/core/widgets/scroll_edge_fade.dart';
import 'package:tawaq/core/widgets/text_menu.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_search_results.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/settings/presentation/provider/theme_settings_provider.dart';
import 'package:tawaq/gen/fonts.gen.dart';
import 'package:tawaq/theme/theme.dart';
import 'package:tawaq/theme/theme_model.dart';

/// Pause in typing before the Quran and the adhkar are searched.
const kJumpDebounce = Duration(milliseconds: 90);

final GlobalKey _box = GlobalKey();

/// Opens the jump box, or closes it when it is open.
///
/// Does nothing while another dialog is on top.
void toggleJumpBox(BuildContext context) {
  if (_box.currentContext case final open?) {
    Navigator.of(open).pop();
    return;
  }
  if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
  final still = reduceMotion(context);
  unawaited(
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: context.l10n.close,
      barrierColor: kDialogBackdrop,
      transitionDuration: still
          ? Duration.zero
          : const Duration(milliseconds: 160),
      pageBuilder: (context, _, _) => JumpBox(key: _box),
      transitionBuilder: dialogTransition,
    ),
  );
}

/// One field that reaches everything: any place in the Quran, any dhikr, every
/// page and setting, and a hadith search.
class JumpBox extends HookConsumerWidget {
  /// Creates the box. Open it with [toggleJumpBox].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    final text = useTextEditingController();
    final typed = useValueListenable(text).text.trim();
    final searched = useState('');
    final active = useState(0);
    // The text Enter was pressed on before its results were in.
    final enteredEarly = useRef<String?>(null);
    final field = useFocusNode();
    final scroll = useScrollController();
    final rows = useRef(<String, GlobalKey>{});

    useEffect(() {
      active.value = 0;
      if (enteredEarly.value != typed) enteredEarly.value = null;
      if (typed.isEmpty) {
        searched.value = '';
        return null;
      }
      final timer = Timer(kJumpDebounce, () => searched.value = typed);
      return timer.cancel;
    }, [typed]);

    final mushaf = ref.watch(quranMushafControllerProvider);
    // The last answer stays until the next one is in, so the list never blinks.
    final quranSearch = useFuture(
      useMemoized(
        () => searched.value.isEmpty
            ? Future.syncValue(const <QuranSearchResult>[])
            : mushaf
                  .search(searched.value, maxSurahs: 4, maxAyahs: 6)
                  .catchError((Object _) => const <QuranSearchResult>[]),
        [mushaf, searched.value],
      ),
    );
    final quran = quranSearch.data;
    final adhkarSearch = searched.value.length < 2
        ? null
        : ref.watch(fortressSearchResultsProvider(searched.value));
    final lastAdhkar = useRef(FortressSearchResults.empty);
    if (adhkarSearch == null) {
      lastAdhkar.value = FortressSearchResults.empty;
    } else if (adhkarSearch.value case final found?) {
      lastAdhkar.value = found;
    }

    // Matched against the text itself, so these never wait for a search.
    final pages = typed.isEmpty
        ? const <JumpItem>[]
        : jumpPageMatches(
            l10n,
            typed,
            canSwitchTheme:
                ref.watch(
                  themeProvider.select((theme) => theme.value?.appPalette),
                ) !=
                AppPalette.omarchy,
          );
    final items = typed.isEmpty
        ? jumpSuggestions(
            l10n,
            quranPage: ref.watch(
              quranScreenSettingsProvider.select(
                (settings) => settings.value?.lastPageNumber,
              ),
            ),
            adhkar: ref.watch(fortressRecommendedCategoriesProvider),
          )
        : [
            ...pages,
            ...jumpQuranMatches(l10n, mushaf, quran ?? const []),
            ...jumpAdhkarMatches(lastAdhkar.value),
            if (typed.length > 1) jumpHadithSearch(l10n, typed),
          ];
    // Read when a key arrives: two keys can come before the next frame.
    int current() =>
        items.isEmpty ? 0 : active.value.clamp(0, items.length - 1);
    final searching =
        typed.isNotEmpty &&
        (searched.value != typed ||
            quranSearch.connectionState != ConnectionState.done ||
            (adhkarSearch?.isLoading ?? false));

    void open(JumpItem item) {
      final target = (
        router: GoRouter.of(context),
        container: ProviderScope.containerOf(context, listen: false),
      );
      Navigator.of(context).pop();
      item.open(target);
    }

    void enter() {
      final now = text.text.trim();
      if (now != typed || (searching && current() >= pages.length)) {
        enteredEarly.value = now;
      } else if (items.isNotEmpty) {
        open(items[current()]);
      }
    }

    useEffect(() {
      if (searching || enteredEarly.value != typed) return null;
      enteredEarly.value = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Hadith words leave this computer, so only a row that was on screen
        // when it was chosen sends them.
        if (context.mounted &&
            items.isNotEmpty &&
            items[current()].group != JumpGroup.hadith) {
          enter();
        }
      });
      return null;
    }, [searching, typed]);

    void move(int by) {
      if (items.isEmpty) return;
      final next = (current() + by) % items.length;
      active.value = next;
      final row = rows.value[items[next].id]?.currentContext;
      if (row != null) {
        unawaited(Scrollable.ensureVisible(row, alignment: 0.5));
      }
    }

    final size = MediaQuery.sizeOf(context);
    final narrow = size.width < 600;

    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            narrow ? AppSpacing.lg : size.height * 0.13,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 640,
              maxHeight: size.height * (narrow ? 0.9 : 0.66),
            ),
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: theme.radii.xl,
                border: Border.all(color: colors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 48,
                    offset: const Offset(0, 18),
                  ),
                ],
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Focus(
                      skipTraversal: true,
                      canRequestFocus: false,
                      onKeyEvent: (_, event) {
                        if (event is KeyUpEvent) return KeyEventResult.ignored;
                        switch (event.logicalKey) {
                          case LogicalKeyboardKey.arrowDown:
                            move(1);
                          case LogicalKeyboardKey.arrowUp:
                            move(-1);
                          case LogicalKeyboardKey.escape:
                            Navigator.of(context).pop();
                          default:
                            return KeyEventResult.ignored;
                        }
                        return KeyEventResult.handled;
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          spacing: AppSpacing.md,
                          children: [
                            Icon(
                              FLucideIcons.search,
                              size: 20,
                              color: colors.mutedForeground,
                            ),
                            Expanded(
                              child: TextField(
                                key: const ValueKey('jump-field'),
                                controller: text,
                                focusNode: field,
                                autofocus: true,
                                contextMenuBuilder: TextMenu.field,
                                textInputAction: TextInputAction.go,
                                cursorColor: colors.primary,
                                style: theme.typography.body.lg.copyWith(
                                  color: colors.foreground,
                                ),
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  hintText: l10n.jumpHint,
                                  hintMaxLines: 1,
                                  hintStyle: theme.typography.body.lg.copyWith(
                                    color: colors.mutedForeground,
                                  ),
                                ),
                                onSubmitted: (_) {
                                  enter();
                                  field.requestFocus();
                                },
                              ),
                            ),
                            FButton.icon(
                              variant: .ghost,
                              semanticsLabel: l10n.close,
                              onPress: () => Navigator.of(context).pop(),
                              child: const Icon(FLucideIcons.x, size: 18),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(height: 1, color: theme.surfaces.hairline),
                    Flexible(
                      child: items.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(AppSpacing.xl),
                              child: Text(
                                l10n.jumpNoMatches(typed),
                                textAlign: TextAlign.center,
                                style: theme.typography.body.sm.copyWith(
                                  color: colors.mutedForeground,
                                ),
                              ),
                            )
                          : ScrollEdgeFade(
                              color: colors.card,
                              child: SingleChildScrollView(
                                controller: scroll,
                                padding: const EdgeInsets.all(AppSpacing.sm),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    for (final (index, item)
                                        in items.indexed) ...[
                                      if (index > 0 &&
                                          items[index - 1].group != item.group)
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 6,
                                            horizontal: AppSpacing.md,
                                          ),
                                          child: Container(
                                            height: 1,
                                            color: theme.surfaces.hairline,
                                          ),
                                        ),
                                      _JumpRow(
                                        key: rows.value.putIfAbsent(
                                          item.id,
                                          GlobalKey.new,
                                        ),
                                        item: item,
                                        active: index == current(),
                                        onHover: () => active.value = index,
                                        onPress: () => open(item),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _JumpRow extends StatelessWidget {
  const new({
    required this.item,
    required this.active,
    required this.onHover,
    required this.onPress,
    super.key,
  });

  final JumpItem item;

  /// Whether Enter opens this row.
  final bool active;
  final VoidCallback onHover;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    // Adhkar keep the digits their book has.
    String shown(String text) =>
        item.group == JumpGroup.adhkar ? text : localizedDigits(l10n, text);
    final title = shown(item.title);
    final detail = item.detail == null ? null : shown(item.detail!);

    return MouseRegion(
      onHover: (_) => active ? null : onHover(),
      child: FTappable(
        key: ValueKey('jump-${item.id}'),
        semanticsLabel: [title, ?detail, ?item.arabicText].join(', '),
        excludeSemantics: true,
        selected: active,
        onPress: onPress,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            borderRadius: theme.radii.md,
            color: active ? theme.surfaces.selected : null,
          ),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              Icon(
                item.icon,
                size: 18,
                color: active ? colors.primary : colors.mutedForeground,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.md.copyWith(
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (item.arabicText case final verse?)
                      Text(
                        verse,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: item.group == JumpGroup.adhkar
                              ? FontFamily.uthmanTN
                              : FontFamily.uthmanicHafs,
                          fontSize: 20,
                          height: 1.7,
                          color: colors.mutedForeground,
                        ),
                      ),
                  ],
                ),
              ),
              if (detail != null)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 200),
                  child: Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.body.sm.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
