import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/app/app.dart';
import 'package:notice_101/app/preferences/theme_mode_controller.dart';
import 'package:notice_101/core/localization.dart';
import 'package:notice_101/features/notices/domain/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_notices_repository.dart';

/// Reads the real translation files synchronously so EasyLocalization
/// resolves inside the fake-async test zone (no rootBundle I/O).
class FileTranslationLoader extends AssetLoader {
  const FileTranslationLoader();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) {
    final file = File('$path/${locale.languageCode}.json');
    return Future.value(
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>,
    );
  }
}

/// Call once from setUpAll.
Future<void> initTestLocalization() async {
  SharedPreferences.setMockInitialValues({});
  EasyLocalization.logger.enableBuildModes = [];
  await EasyLocalization.ensureInitialized();
}

class NoticeTestApp {
  NoticeTestApp(this.repository, this.preferences, this.container);

  final FakeNoticesRepository repository;
  final SharedPreferences preferences;
  final ProviderContainer container;
}

/// Pumps the real app (real theme, router, screen and generated controller)
/// with the repository overridden by [FakeNoticesRepository]. No plugins,
/// bootstrap or data layer are touched.
Future<NoticeTestApp> pumpNoticeApp(
  WidgetTester tester, {
  FakeNoticesRepository? repository,
  Locale locale = AppLocales.english,
  Map<String, Object> storedPreferences = const {},
  Size logicalSize = const Size(412, 915),
}) async {
  tester.view.physicalSize = logicalSize * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(storedPreferences);
  final preferences = await SharedPreferences.getInstance();
  final repo = repository ?? FakeNoticesRepository();
  final container = ProviderContainer(
    overrides: [
      noticesRepositoryProvider.overrideWithValue(repo),
      appPreferencesProvider.overrideWithValue(preferences),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: EasyLocalization(
        supportedLocales: AppLocales.supported,
        path: AppLocales.path,
        fallbackLocale: AppLocales.fallback,
        startLocale: locale,
        saveLocale: false,
        useOnlyLangCode: true,
        assetLoader: const FileTranslationLoader(),
        child: const NoticeApp(),
      ),
    ),
  );
  // Translations, Localizations delegates and the post-frame load().
  for (var i = 0; i < 4; i++) {
    await tester.pump();
  }
  return NoticeTestApp(repo, preferences, container);
}

/// Pumps fake time in small steps (repeating skeleton/progress animations
/// make pumpAndSettle unsuitable while work is pending).
Future<void> pumpFor(WidgetTester tester, Duration duration) async {
  const step = Duration(milliseconds: 50);
  var elapsed = Duration.zero;
  while (elapsed < duration) {
    await tester.pump(step);
    elapsed += step;
  }
}

void setReducedMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void setTextScale(WidgetTester tester, double factor) {
  tester.platformDispatcher.textScaleFactorTestValue = factor;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Finder byKeyString(String key) => find.byKey(ValueKey<String>(key));
