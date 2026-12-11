import 'package:material_ui/material_ui.dart';

/// Supported app languages. easy_localization persists the chosen locale;
/// without a saved choice it follows the device when it is en/bn, else en.
abstract final class AppLocales {
  static const english = Locale('en');
  static const bangla = Locale('bn');
  static const supported = <Locale>[english, bangla];
  static const fallback = english;
  static const path = 'assets/translations';
}

/// Formats a count with the active locale's digits (Bangla uses ০-৯).
String localizedCount(BuildContext context, int value) =>
    MaterialLocalizations.of(context).formatDecimal(value);

final _timeOnly = RegExp(r'^(\d{1,2}):(\d{2})(?::(\d{2}))?$');

/// Formats the provided `publishedAt` string for display.
///
/// Never invents a date:
/// * a time of day (`HH:mm` or `HH:mm:ss`, the fixture format) is shown as a
///   localized time only, with no date attached;
/// * a full ISO-8601 timestamp is shown as localized date · time;
/// * anything else is shown exactly as provided.
String formatPublishedAt(BuildContext context, String raw) {
  final value = raw.trim();
  final material = MaterialLocalizations.of(context);
  final use24h = MediaQuery.maybeAlwaysUse24HourFormatOf(context) ?? false;

  final timeMatch = _timeOnly.firstMatch(value);
  if (timeMatch != null) {
    final hour = int.parse(timeMatch.group(1)!);
    final minute = int.parse(timeMatch.group(2)!);
    final second = int.parse(timeMatch.group(3) ?? '0');
    if (hour > 23 || minute > 59 || second > 59) return raw;
    return material.formatTimeOfDay(
      TimeOfDay(hour: hour, minute: minute),
      alwaysUse24HourFormat: use24h,
    );
  }

  final parsed = DateTime.tryParse(value);
  if (parsed == null) return raw;
  final local = parsed.toLocal();
  final date = material.formatMediumDate(local);
  final time = material.formatTimeOfDay(
    TimeOfDay.fromDateTime(local),
    alwaysUse24HourFormat: use24h,
  );
  return '$date · $time';
}
