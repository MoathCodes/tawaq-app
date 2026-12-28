import 'dart:async';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:forui_hooks/forui_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/responsive_field_row.dart';
import 'package:tawaq/core/layout/viewport_dialog_constraints.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/flush_end.dart';
import 'package:tawaq/core/widgets/localized_number_editing.dart';
import 'package:tawaq/core/widgets/localized_search_clear_button.dart';
import 'package:tawaq/core/widgets/select_empty_content.dart';
import 'package:tawaq/core/widgets/text_menu.dart';
import 'package:tawaq/feature/prayer/domain/models/location_constants.dart';
import 'package:tawaq/feature/prayer/domain/models/location_failure.dart';
import 'package:tawaq/feature/prayer/presentation/location_display_name.dart';
import 'package:tawaq/feature/prayer/domain/models/place.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';
import 'package:tawaq/feature/settings/domain/services/timezone_catalog.dart';
import 'package:tawaq/feature/settings/presentation/provider/location_provider.dart';
import 'package:tawaq/feature/settings/presentation/widgets/settings_section.dart';
import 'package:tawaq/feature/settings/presentation/widgets/settings_semantics.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/theme.dart';
import 'package:timezone/timezone.dart' as tz;

export 'package:tawaq/feature/prayer/presentation/location_display_name.dart'
    show resolveLocationDisplayName;

/// Default map center (Makkah).
const kDefaultCenter = LatLng(21.4362544, 39.6817387);

/// Maps [error] to a localized message when it is a [LocationException].
String localizeLocationFailure(AppLocalizations l10n, Object error) {
  if (error is! LocationException) return l10n.deviceLocationUnavailable;

  return switch (error.code) {
    LocationFailureCode.timedOut => l10n.deviceLocationTimedOut,
    LocationFailureCode.servicesDisabled => l10n.locationServicesDisabled,
    LocationFailureCode.permissionDenied => l10n.locationPermissionDenied,
    LocationFailureCode.permissionDeniedForever =>
      l10n.locationPermissionDeniedForever,
    LocationFailureCode.coordinatesLookupFailed =>
      l10n.locationCoordinatesLookupFailed,
    LocationFailureCode.placeLookupFailed => l10n.placeSearchFailed,
  };
}

/// Shows a location error toast.
void showLocationError(BuildContext context, String action, Object error) {
  if (!context.mounted) return;
  final l10n = context.l10n;
  showFToast(
    context: context,
    title: Text(l10n.errorOccurredWhile(action)),
    description: Text(localizeLocationFailure(l10n, error)),
  );
}

/// Whether manual location controls are editable.
bool manualLocationControlsEnabled(WidgetRef ref) {
  final ready = ref.watch(prayerSettingsProvider.select((v) => v.hasValue));
  final autoLocation = ref.watch(
    prayerSettingsProvider.select((v) => v.value?.autoLocation ?? false),
  );
  return ready && !autoLocation;
}

/// Primary place search. Timezone policy lives under Advanced.
class LocationControlsRow extends ConsumerWidget {
  /// Creates [LocationControlsRow].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const NonSelectable(child: PlaceSearchField());
  }
}

/// Nominatim place search that runs only on explicit submit (Enter / Search).
///
/// Keystroke autocomplete is forbidden by the Nominatim usage policy; this
/// field never queries until the user submits.
class PlaceSearchField extends HookConsumerWidget {
  /// Creates [PlaceSearchField].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = manualLocationControlsEnabled(ref);
    final locationName = ref.watch(
      prayerSettingsProvider.select((v) => v.value?.locationName),
    );
    final l10n = context.l10n;
    final colors = context.theme.colors;

    final queryController = useTextEditingController();
    final focusNode = useFocusNode();
    final popoverController = useFPopoverController();
    final searchState = useState<AsyncValue<List<Place>>?>(null);
    final requestId = useRef(0);
    final inFlight = useRef(false);

    useListenable(queryController);

    final isSearching = searchState.value?.isLoading ?? false;

    void invalidateSearch() {
      requestId.value++;
      inFlight.value = false;
      searchState.value = null;
    }

    Future<void> hideResults() async {
      invalidateSearch();
      await popoverController.hide();
    }

    // Drop open/in-flight results when auto-location locks the controls.
    useEffect(() {
      if (enabled) return null;
      if (searchState.value == null &&
          popoverController.status == AnimationStatus.dismissed) {
        return null;
      }
      invalidateSearch();
      unawaited(popoverController.hide());
      return null;
    }, [enabled]);

    Future<void> submit() async {
      if (!enabled || inFlight.value) return;
      final query = queryController.text.trim();
      if (query.isEmpty) return;

      final id = ++requestId.value;
      inFlight.value = true;
      searchState.value = const AsyncLoading();
      await popoverController.show();

      try {
        final results = await ref.read(searchPlacesProvider(query).future);
        if (!context.mounted || id != requestId.value) return;
        inFlight.value = false;
        searchState.value = AsyncData(results);
        // Keep the popover as the user left it — do not reopen after dismiss.
      } catch (e, st) {
        if (!context.mounted || id != requestId.value) return;
        inFlight.value = false;
        searchState.value = AsyncError(e, st);
        await popoverController.hide();
        if (!context.mounted) return;
        showLocationError(context, l10n.searchingPlace, e);
      }
    }

    void onQueryChanged(TextEditingValue value) {
      if (searchState.value == null && !inFlight.value) return;
      // Drop stale results when the query changes; do not re-query.
      unawaited(hideResults());
    }

    void selectPlace(Place place) {
      if (!manualLocationControlsEnabled(ref)) return;
      invalidateSearch();
      unawaited(popoverController.hide());
      queryController.text = place.name;
      final errorAction = l10n.changingTimezone;
      unawaited(() async {
        try {
          await ref
              .read(prayerSettingsProvider.notifier)
              .applyLocationBundle(
                coordinates: place.coordinates,
                locationName: place.name,
              );
        } catch (e) {
          if (context.mounted) showLocationError(context, errorAction, e);
        }
      }());
    }

    final hint =
        locationName == null ||
            locationName == LocationConstants.defaultLocationName ||
            locationName == LocationConstants.legacyDefaultLocationName
        ? l10n.searchPlaceQueryHint
        : resolveLocationDisplayName(l10n, locationName);

    final canSubmit =
        enabled && !inFlight.value && queryController.text.trim().isNotEmpty;

    return FPopover(
      control: .managed(
        controller: popoverController,
        onChange: (shown) {
          // User dismissed (outside tap / Escape) while results or loading
          // were showing — invalidate so a late response cannot reopen.
          if (!shown && (searchState.value != null || inFlight.value)) {
            invalidateSearch();
          }
        },
      ),
      constraints: selectPopoverPortalConstraints(context),
      autofocus: true,
      popoverBuilder: (context, _) =>
          _PlaceSearchResults(state: searchState.value, onSelect: selectPlace),
      child: FTextField(
        contextMenuBuilder: TextMenu.field,
        enabled: enabled,
        focusNode: focusNode,
        control: .managed(
          controller: queryController,
          onChange: onQueryChanged,
        ),
        label: Text(
          l10n.searchPlaceLabel,
          style: context.theme.typography.body.md.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        hint: hint,
        textInputAction: TextInputAction.search,
        onSubmit: canSubmit ? (_) => unawaited(submit()) : null,
        clearIconBuilder: localizedSearchClearButton,
        clearable: (value) => enabled && value.text.isNotEmpty,
        prefixBuilder: (_, _, _) => Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Icon(FLucideIcons.mapPin, color: colors.mutedForeground),
        ),
        suffixBuilder: (_, _, _) {
          if (isSearching) {
            return const Padding(
              padding: EdgeInsets.all(AppSpacing.sm),
              child: FCircularProgress(),
            );
          }
          return AppTooltip(
            tipBuilder: (_, _) => Text(l10n.searchPlaceAction),
            child: SettingsSemantics.iconAction(
              label: l10n.searchPlaceAction,
              enabled: canSubmit,
              child: Padding(
                padding: const EdgeInsets.all(1),
                child: FButton.icon(
                  semanticsTooltip: l10n.searchPlaceAction,
                  variant: .ghost,
                  onPress: canSubmit ? () => unawaited(submit()) : null,
                  child: Icon(
                    FLucideIcons.search,
                    color: canSubmit ? colors.primary : colors.mutedForeground,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PlaceSearchResults extends StatelessWidget {
  const new({required this.state, required this.onSelect});

  final AsyncValue<List<Place>>? state;
  final ValueChanged<Place> onSelect;

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      null => const SizedBox.shrink(),
      AsyncLoading() => const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: FCircularProgress()),
      ),
      AsyncError() => const SizedBox.shrink(),
      AsyncData(:final value) when value.isEmpty => buildSelectEmptyContent(
        context,
      ),
      AsyncData(:final value) => FItemGroup(
        maxHeight: 280,
        children: [
          for (final place in value)
            FItem(
              title: Text(place.name),
              subtitle: Text(place.address),
              onPress: () => onSelect(place),
            ),
        ],
      ),
    };
  }
}

/// Timezone select with system-timezone shortcut.
class TimezoneSelect extends HookConsumerWidget {
  /// Creates [TimezoneSelect].
  const new({super.key});

  Future<void> _setTimezone(
    BuildContext context,
    WidgetRef ref, [
    tz.Location? loc,
  ]) async {
    final errorAction = context.l10n.changingTimezone;
    try {
      await ref.read(prayerSettingsProvider.notifier).setSystemTimezone(loc);
    } catch (e) {
      if (context.mounted) showLocationError(context, errorAction, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(prayerSettingsProvider).value;
    final pending = useState(false);
    final enabled = settings != null && !pending.value;
    final location = settings?.timezoneResolved == true
        ? settings?.location
        : null;
    final l10n = context.l10n;
    final colors = context.theme.colors;

    Future<void> useDevice(bool value) async {
      if (settings == null || pending.value) return;
      if (!value) {
        ref.read(prayerSettingsProvider.notifier).useManualTimezone();
        return;
      }
      pending.value = true;
      try {
        await _setTimezone(context, ref);
      } finally {
        if (context.mounted) pending.value = false;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        SettingsSwitch(
          label: l10n.useSystemTimezone,
          value: settings?.useSystemTimezone ?? true,
          enabled: enabled,
          onChange: useDevice,
        ),
        if (settings != null && !settings.timezoneResolved)
          FAlert(
            variant: .destructive,
            title: Text(l10n.timezone),
            subtitle: Text(l10n.deviceTimezoneUnavailable),
          ),
        if (settings?.useSystemTimezone == true)
          Row(
            children: [
              Expanded(
                child: Text(
                  location?.name ?? l10n.deviceTimezoneUnavailable,
                  style: context.theme.typography.body.sm,
                ),
              ),
              FlushEnd(
                child: FButton.icon(
                  variant: .ghost,
                  semanticsTooltip: l10n.retryAction,
                  onPress: enabled ? () => useDevice(true) : null,
                  child: const Icon(FLucideIcons.refreshCw, size: 16),
                ),
              ),
            ],
          ),
        FSelect<tz.Location>.searchBuilder(
          enabled: enabled && !settings.useSystemTimezone,
          contentConstraints: selectPopoverPortalConstraints(context),
          control: .lifted(
            value: location,
            onChange: (v) {
              if (v != null) unawaited(_setTimezone(context, ref, v));
            },
          ),
          label: Text(l10n.timezone),
          format: (loc) => loc.name,
          searchFieldProperties: FSelectSearchFieldProperties(
            hint: l10n.searchForMore,
          ),
          prefixBuilder: (_, _, _) => Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Icon(FLucideIcons.clock, color: colors.secondaryForeground),
          ),
          filter: (query) async {
            final catalog = ref.read(timezoneCatalogProvider);
            final locations = location == null
                ? catalog
                : sortTimezones(locations: catalog, selected: location);
            return query.isEmpty
                ? locations
                : locations.where(
                    (l) => l.name.toLowerCase().contains(query.toLowerCase()),
                  );
          },
          contentBuilder: (_, _, data) => data
              .take(16)
              .map((l) => FSelectItem(title: Text(l.name), value: l))
              .toList(),
          contentEmptyBuilder: (_, _) => buildSelectEmptyContent(context),
          contentLoadingBuilder: (_, _) => const FCircularProgress(),
        ),
      ],
    );
  }
}

/// Manual latitude/longitude text fields.
class CoordinatesRow extends ConsumerWidget {
  /// Creates [CoordinatesRow].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coordinates = ref.watch(
      prayerSettingsProvider.select((v) => v.value?.coordinates),
    );
    if (coordinates == null) return const SizedBox.shrink();

    final l10n = context.l10n;
    return NonSelectable(
      child: ResponsiveFieldRow(
        maxColumns: 2,
        children: [
          _CoordinateField(
            isLatitude: true,
            label: l10n.latitude,
            min: -90,
            max: 90,
          ),
          _CoordinateField(
            isLatitude: false,
            label: l10n.longitude,
            min: -180,
            max: 180,
          ),
        ],
      ),
    );
  }
}

class _CoordinateField extends HookConsumerWidget {
  const new({
    required this.isLatitude,
    required this.label,
    required this.min,
    required this.max,
  });

  final bool isLatitude;
  final String label;
  final double min;
  final double max;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = manualLocationControlsEnabled(ref);
    final coordinates = ref.watch(
      prayerSettingsProvider.select((v) => v.value?.coordinates),
    );
    if (coordinates == null) return const SizedBox.shrink();

    final value = isLatitude
        ? coordinates.latitude.toStringAsFixed(7)
        : coordinates.longitude.toStringAsFixed(7);

    final controller = useMemoized(
      () => LocalizedNumberController(text: value),
    );
    useEffect(() => controller.dispose, [controller]);
    final focusNode = useFocusNode();

    useValueChanged<String, void>(value, (_, _) {
      if (!focusNode.hasFocus) controller.text = value;
      return;
    });

    useEffect(() {
      void onFocusChanged() {
        if (focusNode.hasFocus) return;
        final parsed = double.tryParse(controller.text);
        if (parsed == null) {
          controller.text = value;
          return;
        }
        final coords = ref.read(
          prayerSettingsProvider.select((s) => s.value?.coordinates),
        );
        if (coords == null) return;

        final newCoords = isLatitude
            ? Coordinates(parsed, coords.longitude)
            : Coordinates(coords.latitude, parsed);
        if (newCoords.latitude == coords.latitude &&
            newCoords.longitude == coords.longitude) {
          return;
        }
        unawaited(() async {
          try {
            await ref
                .read(prayerSettingsProvider.notifier)
                .applyLocationBundle(coordinates: newCoords);
          } catch (e) {
            controller.text = value;
            if (context.mounted) {
              showLocationError(context, context.l10n.changingTimezone, e);
            }
          }
        }());
      }

      focusNode.addListener(onFocusChanged);
      return () => focusNode.removeListener(onFocusChanged);
    }, [focusNode, controller, value, isLatitude]);

    return FTextField(
      contextMenuBuilder: TextMenu.field,
      enabled: enabled,
      focusNode: focusNode,
      control: .managed(controller: controller),
      label: Text(label),
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      inputFormatters: [
        const WesternDigitsFormatter(),
        FilteringTextInputFormatter.allow(RegExp('[0-9.-]')),
        _CoordinateRangeFormatter(min: min, max: max),
      ],
    );
  }
}

class _CoordinateRangeFormatter extends TextInputFormatter {
  const new({required this.min, required this.max});

  final double min;
  final double max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty || text == '-' || text == '.') return newValue;

    final parsed = double.tryParse(text);
    return (parsed != null && parsed >= min && parsed <= max)
        ? newValue
        : oldValue;
  }
}
