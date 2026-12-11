import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'features/notices/data/connectivity_input.dart';
import 'features/notices/data/dio_notices_repository.dart';
import 'features/notices/data/notice_fixtures.dart';
import 'features/notices/data/notices_mock_api.dart';
import 'features/notices/data/read_flag_storage.dart';
import 'features/notices/domain/notices_repository.dart';

/// Composition root for the notices data layer (local mock only).
///
/// `main` overrides `noticesRepositoryProvider` with the result. Optional
/// parameters exist for deterministic tests; production uses the defaults:
/// bundled fixtures, device transport state, 5 s fetch and 650 ms saves.
Future<NoticesRepository> createNoticesRepository(
  SharedPreferences preferences, {
  AssetBundle? bundle,
  ConnectivityInput? connectivity,
  Duration fetchDelay = mockFetchDelay,
  Duration saveDelay = mockSaveDelay,
}) async {
  final fixtures = await loadNoticeFixtures(bundle ?? rootBundle);
  final api = NoticesMockApi(
    fixtures: fixtures,
    storage: SharedPreferencesReadFlagStorage(preferences),
    connectivity: connectivity ?? PlatformConnectivityInput(),
    fetchDelay: fetchDelay,
    saveDelay: saveDelay,
  );
  return DioNoticesRepository(api);
}
