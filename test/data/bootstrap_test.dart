import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/bootstrap.dart';
import 'package:notice_101/features/notices/data/read_flag_storage.dart';
import 'package:notice_101/features/notices/domain/notices_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('composes a working repository from bundled fixtures', () async {
    final prefs = await SharedPreferences.getInstance();

    // Default platform connectivity input is used; with no plugin in the
    // test host it must degrade to "online" rather than blocking the mock.
    final NoticesRepository repository = await createNoticesRepository(
      prefs,
      fetchDelay: Duration.zero,
      saveDelay: Duration.zero,
    );

    expect(repository.emptyResponse, isFalse);
    expect(await repository.fetchNotices(), hasLength(12));
    expect(await repository.fetchNotices(unreadOnly: true), hasLength(6));
  });

  test('read flags persist across a recomposed (restarted) app', () async {
    final prefs = await SharedPreferences.getInstance();
    final first = await createNoticesRepository(
      prefs,
      fetchDelay: Duration.zero,
      saveDelay: Duration.zero,
    );
    await first.markRead('n_001');
    expect(prefs.getString(readFlagsPreferenceKey), contains('"n_001":true'));

    final second = await createNoticesRepository(
      prefs,
      fetchDelay: Duration.zero,
      saveDelay: Duration.zero,
    );
    final unread = await second.fetchNotices(unreadOnly: true);
    expect(unread.map((n) => n.id), isNot(contains('n_001')));
    expect(unread, hasLength(5));
  });
}
