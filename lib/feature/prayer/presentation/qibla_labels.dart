import 'package:intl/intl.dart' show NumberFormat;
import 'package:tawaq/feature/prayer/domain/qibla.dart';
import 'package:tawaq/feature/prayer/presentation/localized_digits.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// Localized name of [point].
String compassPointName(AppLocalizations l10n, CompassPoint point) =>
    switch (point) {
      CompassPoint.north => l10n.qiblaNorth,
      CompassPoint.northEast => l10n.qiblaNorthEast,
      CompassPoint.east => l10n.qiblaEast,
      CompassPoint.southEast => l10n.qiblaSouthEast,
      CompassPoint.south => l10n.qiblaSouth,
      CompassPoint.southWest => l10n.qiblaSouthWest,
      CompassPoint.west => l10n.qiblaWest,
      CompassPoint.northWest => l10n.qiblaNorthWest,
    };

/// [bearing] with one decimal, as shown on the page.
String qiblaBearingLabel(AppLocalizations l10n, double bearing) =>
    localizeDigits(NumberFormat('0.0', 'en').format(bearing), l10n.localeName);

/// [distanceKm] in whole kilometres, with thousands separated.
String qiblaDistanceLabel(AppLocalizations l10n, double distanceKm) =>
    localizeDigits(
      NumberFormat.decimalPattern('en').format(distanceKm.round()),
      l10n.localeName,
    );
