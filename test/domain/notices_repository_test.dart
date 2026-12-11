import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/features/notices/domain/notice.dart';
import 'package:notice_101/features/notices/domain/notices_repository.dart';

/// FAKE test double: exists only to prove the published interface shape
/// compiles exactly as documented in contracts/notices.md.
class _ContractFakeRepository implements NoticesRepository {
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
  test('NoticeFailure carries a typed kind and no raw message', () {
    const failure = NoticeFailure(NoticeFailureKind.offline);

    expect(failure.kind, NoticeFailureKind.offline);
    expect(failure, isA<Exception>());
    expect(failure, const NoticeFailure(NoticeFailureKind.offline));
    expect(failure == const NoticeFailure(NoticeFailureKind.save), isFalse);
    expect(failure.toString(), 'NoticeFailure(offline)');
  });

  test('NoticeFailureKind covers offline, load, save and storage', () {
    expect(NoticeFailureKind.values, [
      NoticeFailureKind.offline,
      NoticeFailureKind.load,
      NoticeFailureKind.save,
      NoticeFailureKind.storage,
    ]);
  });

  test('NoticesRepository exposes the documented contract', () async {
    final NoticesRepository repository = _ContractFakeRepository();

    expect(await repository.fetchNotices(), isEmpty);
    expect(await repository.fetchNotices(unreadOnly: true), isEmpty);
    repository.emptyResponse = true;
    expect(repository.emptyResponse, isTrue);
    await repository.markRead('n_001');
    await repository.markAllRead();
    await repository.reset();
    repository
      ..failNextLoad()
      ..failNextSave();
  });
}
