import 'package:flutter/widgets.dart';

/// Stable keys from contracts/notices.md for tests and phone journeys.
abstract final class NoticeKeys {
  static ValueKey<String> notice(String id) => ValueKey<String>('notice-$id');
  static ValueKey<String> noticeBody(String id) =>
      ValueKey<String>('notice-body-$id');
  static ValueKey<String> noticeStatus(String id) =>
      ValueKey<String>('notice-status-$id');

  static const filterAll = ValueKey<String>('filter-all');
  static const filterUnread = ValueKey<String>('filter-unread');
  static const markAllRead = ValueKey<String>('mark-all-read');
  static const preferences = ValueKey<String>('preferences');
  static const debugControls = ValueKey<String>('debug-controls');
  static const failNextLoad = ValueKey<String>('fail-next-load');
  static const failNextSave = ValueKey<String>('fail-next-save');
  static const emptyResponse = ValueKey<String>('empty-response');
  static const resetFixtures = ValueKey<String>('reset-fixtures');
  static const retryLoad = ValueKey<String>('retry-load');
  static const retrySave = ValueKey<String>('retry-save');
  static const stateLoading = ValueKey<String>('state-loading');
  static const stateEmpty = ValueKey<String>('state-empty');
  static const stateError = ValueKey<String>('state-error');

  // Additional UI-owned keys (not in the contract list, but stable).
  static const stateCaughtUp = ValueKey<String>('state-caught-up');
  static const stateRefreshError = ValueKey<String>('state-refresh-error');
  static const noticeList = ValueKey<String>('notice-list');
  static const showAll = ValueKey<String>('show-all');
  static const refreshEmpty = ValueKey<String>('refresh-empty');
  static const saveErrorSnackbar = ValueKey<String>('save-error-snackbar');
  static const languageEn = ValueKey<String>('language-en');
  static const languageBn = ValueKey<String>('language-bn');
  static const themeSystem = ValueKey<String>('theme-system');
  static const themeLight = ValueKey<String>('theme-light');
  static const themeDark = ValueKey<String>('theme-dark');
}
