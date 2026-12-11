import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/preferences/theme_mode_controller.dart';
import 'bootstrap.dart';
import 'core/fonts.dart';
import 'core/localization.dart';
import 'features/notices/domain/providers.dart';

Future<void> main() async {
  runApp(await composeApp());
}

/// Composition root: the only UI-side file that touches bootstrap (data).
/// Screens only see the repository through the domain provider.
Future<Widget> composeApp() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await loadBundledFonts();
  final preferences = await SharedPreferences.getInstance();
  final repository = await createNoticesRepository(preferences);

  return ProviderScope(
    overrides: [
      noticesRepositoryProvider.overrideWithValue(repository),
      appPreferencesProvider.overrideWithValue(preferences),
    ],
    child: EasyLocalization(
      supportedLocales: AppLocales.supported,
      path: AppLocales.path,
      fallbackLocale: AppLocales.fallback,
      useOnlyLangCode: true,
      child: const NoticeApp(),
    ),
  );
}
