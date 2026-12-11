import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/features/notices/domain/notice.dart';
import 'package:notice_101/features/notices/domain/notices_repository.dart';
import 'package:notice_101/features/notices/domain/providers.dart';

/// FAKE repository used only to prove override injection.
class _FakeRepository implements NoticesRepository {
  @override
  bool emptyResponse = false;
  @override
  Future<List<Notice>> fetchNotices({bool unreadOnly = false}) async =>
      const [];
  @override
  Future<void> markRead(String id) async {}
  @override
  Future<void> markAllRead() async {}
  @override
  Future<void> reset() async {}
  @override
  void failNextLoad() {}
  @override
  void failNextSave() {}
}

void main() {
  test('noticesRepositoryProvider must be overridden', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(() => container.read(noticesRepositoryProvider), throwsA(anything));
  });

  test('noticesRepositoryProvider returns the injected repository', () {
    final fake = _FakeRepository();
    final container = ProviderContainer(
      overrides: [noticesRepositoryProvider.overrideWithValue(fake)],
    );
    addTearDown(container.dispose);

    expect(container.read(noticesRepositoryProvider), same(fake));
  });
}
