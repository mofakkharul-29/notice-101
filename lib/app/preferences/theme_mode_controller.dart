import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'theme_mode_controller.g.dart';

/// App-level preferences injection boundary (hand-written, like the domain
/// repository provider). Overridden in main.dart and in widget tests.
final appPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override appPreferencesProvider in main'),
);

/// Saved System/Light/Dark appearance.
@Riverpod(keepAlive: true)
class ThemeModeController extends _$ThemeModeController {
  static const storageKey = 'notice101.theme_mode';

  @override
  ThemeMode build() =>
      parse(ref.watch(appPreferencesProvider).getString(storageKey));

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await ref.read(appPreferencesProvider).setString(storageKey, mode.name);
  }

  static ThemeMode parse(String? stored) => ThemeMode.values.firstWhere(
    (mode) => mode.name == stored,
    orElse: () => ThemeMode.system,
  );
}
