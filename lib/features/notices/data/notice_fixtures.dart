import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/notice.dart';

/// Bundled fictional notices served by the local mock API.
const noticeFixturesAsset = 'assets/data/notices.json';

/// Loads the bundled fixtures (with their default read flags).
Future<List<Notice>> loadNoticeFixtures(AssetBundle bundle) async {
  final raw = await bundle.loadString(noticeFixturesAsset);
  return parseNoticeFixtures(raw);
}

/// Parses a fixture JSON document: `{"notices": [ ... ]}`.
List<Notice> parseNoticeFixtures(String raw) {
  final decoded = jsonDecode(raw) as Map<String, Object?>;
  final list = decoded['notices'] as List<Object?>;
  return List.unmodifiable(
    list.map((item) => Notice.fromJson(item as Map<String, Object?>)),
  );
}
