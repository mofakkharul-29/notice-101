import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'theme/app_theme.dart';

/// Static weights extracted from the official notofonts/bengali release
/// NotoSansBengali-v3.011 (hinted TTF). License: assets/fonts/OFL.txt.
const bengaliFontAssets = <String>[
  'assets/fonts/NotoSansBengali-Regular.ttf',
  'assets/fonts/NotoSansBengali-Medium.ttf',
  'assets/fonts/NotoSansBengali-SemiBold.ttf',
  'assets/fonts/NotoSansBengali-Bold.ttf',
];

/// Registers the bundled Bangla font family from the asset bundle so it is
/// available offline even when pubspec only lists the assets/fonts/ folder.
/// A missing asset must never block app start; the platform fallback is used.
Future<void> loadBundledFonts({AssetBundle? bundle}) async {
  final source = bundle ?? rootBundle;
  final loader = FontLoader(AppTheme.bengaliFontFamily);
  for (final asset in bengaliFontAssets) {
    loader.addFont(source.load(asset));
  }
  try {
    await loader.load();
  } on Object catch (error) {
    debugPrint('Bundled Bangla font unavailable: $error');
  }
}
