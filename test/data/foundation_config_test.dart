import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Static checks on foundation-owned project files (run from package root).
void main() {
  final pubspec = File('pubspec.yaml').readAsStringSync();
  final gitignore = File('.gitignore').readAsLinesSync();
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();

  test('material_ui is a dependency (UI imports material_ui.dart)', () {
    expect(pubspec, contains(RegExp(r'^  material_ui: \^', multiLine: true)));
  });

  test('unused cupertino_icons is not a dependency', () {
    expect(pubspec, isNot(contains('cupertino_icons')));
    expect(pubspec.toLowerCase(), isNot(contains('cupertino icons')));
  });

  test('declares data, translations and fonts asset directories', () {
    for (final dir in [
      'assets/data/',
      'assets/translations/',
      'assets/fonts/',
    ]) {
      expect(pubspec, contains('    - $dir'));
      expect(Directory(dir).existsSync(), isTrue, reason: dir);
    }
  });

  test('Android app label and id match the specification', () {
    expect(manifest, contains('android:label="Notice 101"'));
    expect(manifest, isNot(contains('notice_101')));
    expect(gradle, contains('applicationId = "com.mofakkharul.notice101"'));
    expect(gradle, contains('namespace = "com.mofakkharul.notice101"'));
  });

  test('.gitignore excludes local artifacts but keeps generated code', () {
    for (final rule in ['.dart_tool/', '/build/', '.fvm/', '.font-dl/']) {
      expect(gitignore, contains(rule));
    }
    for (final line in gitignore) {
      expect(line, isNot(contains('.g.dart')), reason: line);
      expect(line, isNot(contains('.freezed.dart')), reason: line);
    }
  });
}
