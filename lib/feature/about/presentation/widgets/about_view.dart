import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/utils/external_link_provider.dart';
import 'package:tawaq/core/utils/package_metadata_provider.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/feature/about/data/new_version_provider.dart';
import 'package:tawaq/feature/about/domain/models/about_content.dart';
import 'package:tawaq/feature/about/presentation/about_strings.dart';
import 'package:tawaq/gen/assets.gen.dart';
import 'package:tawaq/theme/theme.dart';

/// What the About section of Settings shows.
///
/// Pure presentation over an [AboutContent]; every section is hidden when its
/// backing list is empty, so it adapts to whatever lives in `about_info.dart`.
class AboutView extends ConsumerWidget {
  /// Creates an [AboutView].
  const new({required this.content, super.key});

  /// The content to render.
  final AboutContent content;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final colors = theme.colors;

    final sections = <Widget>[
      _AboutHeader(
        content: content,
        version: content.version.isNotEmpty
            ? content.version
            : ref
                  .watch(packageMetadataProvider)
                  .when(
                    data: (info) => '${info.version}+${info.buildNumber}',
                    loading: () => AboutStrings.versionLoading.resolve(context),
                    error: (_, _) =>
                        AboutStrings.versionUnavailable.resolve(context),
                  ),
      ),
      if (ref.watch(newVersionProvider).value case final update?)
        FTileGroup(
          divider: .full,
          children: [
            _linkTile(
              context,
              AboutLink(
                icon: FLucideIcons.download,
                label: AboutStrings.newVersion(update.name),
                url: '${update.page}',
              ),
            ),
          ],
        ),
      if (content.facts.isNotEmpty) _AboutFacts(facts: content.facts),
      if (content.links.isNotEmpty)
        _AboutSection(
          title: AboutStrings.links.resolve(context),
          child: FTileGroup(
            divider: .full,
            children: [
              for (final link in content.links) _linkTile(context, link),
            ],
          ),
        ),
      if (content.credits.isNotEmpty)
        _AboutSection(
          title: AboutStrings.credits.resolve(context),
          child: FTileGroup(
            divider: .full,
            children: [
              for (final credit in content.credits)
                _creditTile(context, credit),
            ],
          ),
        ),
      if (content.acknowledgements.isNotEmpty)
        _AboutSection(
          title: AboutStrings.acknowledgements.resolve(context),
          child: FTileGroup(
            divider: .full,
            children: [
              for (final ack in content.acknowledgements)
                _acknowledgementTile(context, ack),
            ],
          ),
        ),
      if (content.legal != null)
        Text(
          content.legal!.resolve(context),
          textAlign: TextAlign.center,
          style: theme.typography.body.xs.copyWith(
            color: colors.mutedForeground,
          ),
        ),
      const SizedBox(height: AppSpacing.xs),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xl,
      children: [...sections],
    );
  }

  FTile _linkTile(BuildContext context, AboutLink link) => FTile(
    prefix: Icon(link.icon),
    title: _rowTitle(context, link.label.resolve(context)),
    subtitle: link.description == null
        ? null
        : _rowSubtitle(context, link.description!.resolve(context)),
    suffix: const Icon(FLucideIcons.arrowUpRight),
    onPress: () => unawaited(_openAboutLink(context, link.url)),
  );

  FTile _creditTile(BuildContext context, AboutCredit credit) => FTile(
    prefix: Icon(credit.icon),
    title: _rowTitle(context, credit.name.resolve(context)),
    subtitle: credit.role == null
        ? null
        : _rowSubtitle(context, credit.role!.resolve(context)),
    suffix: credit.url == null ? null : const Icon(FLucideIcons.arrowUpRight),
    onPress: credit.url == null
        ? null
        : () => unawaited(_openAboutLink(context, credit.url!)),
  );

  FTile _acknowledgementTile(BuildContext context, AboutAcknowledgement ack) =>
      FTile(
        prefix: const Icon(FLucideIcons.layers),
        title: _rowTitle(context, ack.name),
        subtitle: ack.description == null
            ? null
            : _rowSubtitle(context, ack.description!.resolve(context)),
        suffix: ack.url == null ? null : const Icon(FLucideIcons.arrowUpRight),
        onPress: ack.url == null
            ? null
            : () => unawaited(_openAboutLink(context, ack.url!)),
      );
}

// The sizes of a settings row.
Text _rowTitle(BuildContext context, String text) => Text(
  text,
  style: context.theme.typography.body.md.copyWith(fontWeight: FontWeight.w500),
);

Text _rowSubtitle(BuildContext context, String text) => Text(
  text,
  style: context.theme.typography.body.sm.copyWith(
    color: context.theme.colors.mutedForeground,
  ),
);

class _AboutHeader extends StatelessWidget {
  const new({required this.content, required this.version});
  final String version;

  final AboutContent content;

  static const _iconSize = 48.0;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final typography = theme.typography;

    return Row(
      spacing: AppSpacing.md,
      children: [
        ClipRRect(
          borderRadius: theme.radii.md,
          child: Assets.images.appIcon.image(
            width: _iconSize,
            height: _iconSize,
            // The file is far larger than it is shown, and an opened picture
            // stays in memory.
            cacheWidth: (_iconSize * MediaQuery.devicePixelRatioOf(context))
                .ceil(),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                content.appName,
                style: typography.body.lg.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                version,
                style: typography.body.sm.copyWith(
                  color: colors.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> _openAboutLink(BuildContext context, String url) async {
  final container = ProviderScope.containerOf(context, listen: false);
  try {
    if (await container.read(externalLinkLauncherProvider)(Uri.parse(url)))
      return;
  } catch (error, stack) {
    container
        .read(loggerProvider)
        .w('Could not open external link', error: error, stackTrace: stack);
  }
  if (!context.mounted) return;
  await showAppDialog<void>(
    context: context,
    builder: (dialogContext) => TawaqDialogShell(
      title: AboutStrings.linkFailed.resolve(context),
      width: 440,
      action: DialogActions([
        FButton(
          mainAxisSize: MainAxisSize.min,
          onPress: () async {
            await _copyAboutLink(context, url);
            if (dialogContext.mounted) Navigator.of(dialogContext).pop();
          },
          child: Text(AboutStrings.copyLink.resolve(context)),
        ),
      ]),
      child: ScopedSelectableText(url, style: context.theme.typography.body.md),
    ),
  );
}

Future<void> _copyAboutLink(BuildContext context, String url) async {
  await Clipboard.setData(ClipboardData(text: url));
  if (!context.mounted) return;
  showFToast(
    context: context,
    title: Text(AboutStrings.linkCopied.resolve(context)),
  );
}

/// A labelled section: a heading above arbitrary [child] content.
class _AboutSection extends StatelessWidget {
  const new({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: theme.typography.body.lg.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// The horizontal strip of quick-fact pills below the header.
class _AboutFacts extends StatelessWidget {
  const new({required this.facts});

  final List<AboutFact> facts;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [for (final fact in facts) _FactChip(fact: fact)],
    );
  }
}

class _FactChip extends StatelessWidget {
  const new({required this.fact});

  final AboutFact fact;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.secondary,
        borderRadius: theme.radii.full,
        border: Border.all(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.xs,
          children: [
            Icon(fact.icon, size: 14, color: colors.mutedForeground),
            Text(
              fact.label.resolve(context),
              style: theme.typography.body.xs.copyWith(
                color: colors.mutedForeground,
              ),
            ),
            Text(
              fact.value.resolve(context),
              style: theme.typography.body.xs.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
