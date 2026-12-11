import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/features/notices/data/read_flag_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

/// FAKE platform store whose writes report failure (simulated disk error).
class _RejectingStore extends SharedPreferencesStorePlatform {
  _RejectingStore([this.stored = const {}]);

  /// Values already on "disk" before writes started failing.
  final Map<String, Object> stored;

  @override
  Future<bool> clear() async => false;
  @override
  Future<bool> clearWithParameters(ClearParameters parameters) async => false;
  @override
  Future<Map<String, Object>> getAll() async => Map.of(stored);
  @override
  Future<Map<String, Object>> getAllWithParameters(
    GetAllParameters parameters,
  ) async => Map.of(stored);
  @override
  Future<bool> remove(String key) async => false;
  @override
  Future<bool> setValue(String valueType, String key, Object value) async =>
      false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SharedPreferencesReadFlagStorage', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('reads an empty map when nothing was saved', () async {
      final storage = SharedPreferencesReadFlagStorage(
        await SharedPreferences.getInstance(),
      );
      expect(storage.read(), isEmpty);
    });

    test('writes all flags atomically as one JSON map under one key', () async {
      final prefs = await SharedPreferences.getInstance();
      final storage = SharedPreferencesReadFlagStorage(prefs);

      final ok = await storage.write({'n_001': true, 'n_003': false});

      expect(ok, isTrue);
      expect(prefs.getKeys(), {readFlagsPreferenceKey});
      expect(
        prefs.getString(readFlagsPreferenceKey),
        '{"n_001":true,"n_003":false}',
      );
      expect(storage.read(), {'n_001': true, 'n_003': false});
    });

    test('a fresh instance (process restart) reads persisted flags', () async {
      SharedPreferences.setMockInitialValues({
        readFlagsPreferenceKey: '{"n_002":false,"n_007":true}',
      });
      final storage = SharedPreferencesReadFlagStorage(
        await SharedPreferences.getInstance(),
      );
      expect(storage.read(), {'n_002': false, 'n_007': true});
    });

    test('ignores corrupt stored data instead of crashing', () async {
      SharedPreferences.setMockInitialValues({
        readFlagsPreferenceKey: '{not json',
      });
      final storage = SharedPreferencesReadFlagStorage(
        await SharedPreferences.getInstance(),
      );
      expect(storage.read(), isEmpty);

      SharedPreferences.setMockInitialValues({
        readFlagsPreferenceKey: '{"n_001":"yes","n_002":true}',
      });
      final storage2 = SharedPreferencesReadFlagStorage(
        await SharedPreferences.getInstance(),
      );
      expect(storage2.read(), {'n_002': true});
    });

    test('clear removes the stored map', () async {
      final prefs = await SharedPreferences.getInstance();
      final storage = SharedPreferencesReadFlagStorage(prefs);
      await storage.write({'n_001': true});

      expect(await storage.clear(), isTrue);
      expect(prefs.containsKey(readFlagsPreferenceKey), isFalse);
      expect(storage.read(), isEmpty);
    });
  });

  test('reports failure when the platform rejects the write', () async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesStorePlatform.instance = _RejectingStore();
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.resetStatic();
    final storage = SharedPreferencesReadFlagStorage(
      await SharedPreferences.getInstance(),
    );

    expect(await storage.write({'n_001': true}), isFalse);
    // Cache must not pretend the rejected write was saved.
    expect(storage.read(), isEmpty);
    expect(await storage.clear(), isFalse);
  });

  test('a rejected write or clear keeps the previously saved flags', () async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesStorePlatform.instance = _RejectingStore({
      'flutter.$readFlagsPreferenceKey': '{"n_001":true,"n_003":false}',
    });
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.resetStatic();
    final storage = SharedPreferencesReadFlagStorage(
      await SharedPreferences.getInstance(),
    );
    expect(storage.read(), {'n_001': true, 'n_003': false});

    expect(await storage.write({'n_001': true, 'n_003': true}), isFalse);
    expect(storage.read(), {'n_001': true, 'n_003': false});

    expect(await storage.clear(), isFalse);
    expect(storage.read(), {'n_001': true, 'n_003': false});
  });
}
