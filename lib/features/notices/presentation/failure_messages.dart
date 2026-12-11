// The contract places NoticeFailureKind in the domain repository file.
import '../domain/notices_repository.dart';

/// Translation keys for friendly failure copy. Raw errors are never shown.
abstract final class FailureMessages {
  static bool isOffline(NoticeFailureKind? kind) =>
      kind == NoticeFailureKind.offline;

  static String loadTitle(NoticeFailureKind? kind) =>
      isOffline(kind) ? 'error.offline_title' : 'error.load_title';

  static String loadBody(NoticeFailureKind? kind) =>
      isOffline(kind) ? 'error.offline_body' : 'error.load_body';

  static String refresh(NoticeFailureKind? kind) =>
      isOffline(kind) ? 'error.refresh_offline' : 'error.refresh_failed';

  static String save(NoticeFailureKind? kind) =>
      isOffline(kind) ? 'save_error.offline' : 'save_error.failed';
}
