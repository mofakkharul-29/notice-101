# Shared contracts and ownership

Read docs/specification.md. All exact names below are binding unless parent changes contract. Package notice_101. SDK /Users/rafsun/fvm/versions/3.50.3/bin (prepend PATH). No commits/push/merge from children.

## Foundation/data child ownership

pubspec.yaml/lock, .gitignore, .metadata, .fvmrc, analysis_options.yaml, android/**, web/** if generated, lib/bootstrap.dart, lib/features/notices/domain/**, lib/features/notices/data/**, assets/data/**, test/data/**, test/domain/**, docs/tdd-data.md. Use flutter create --platforms android --project-name notice_101 --org com.mofakkharul without overwriting existing docs/contracts. Remove stock counter app/test (do not create owned UI files). Pub dependencies include flutter_riverpod, riverpod_annotation, go_router, dio, freezed_annotation, json_annotation, easy_localization, shared_preferences, connectivity_plus; dev riverpod_generator, freezed, json_serializable, build_runner, flutter_lints, integration_test SDK flutter. Resolve latest compatible published versions, not remembered guesses. Include translation and fonts asset directories in pubspec. Flutter assets/data/notices.json.

Domain `lib/features/notices/domain/notice.dart`: Freezed immutable `Notice` with required String id, category, titleEn, titleBn, bodyEn, bodyBn, publishedAt; required bool isRead. Map JSON snake_case fields using JsonKey; JSON serialization and copyWith. No DateTime fabrication: publishedAt is provided time string.

Domain `lib/features/notices/domain/notices_repository.dart`: abstract interface `NoticesRepository` with `Future<List<Notice>> fetchNotices({bool unreadOnly = false}); Future<void> markRead(String id); Future<void> markAllRead(); Future<void> reset();` plus `bool get emptyResponse; set emptyResponse(bool value); void failNextLoad(); void failNextSave();`. Failure throws typed `NoticeFailure` with enum `NoticeFailureKind { offline, load, save, storage }`; constructor NoticeFailure(NoticeFailureKind kind); no user-facing raw errors.

Domain `lib/features/notices/domain/providers.dart`: hand-written `final noticesRepositoryProvider = Provider<NoticesRepository>((ref) => throw UnimplementedError('Override in bootstrap'));` importing flutter_riverpod. This injection boundary is allowed hand-written; controller uses generated provider.

Data implements Dio HttpClientAdapter for GET /notices (5 seconds default) optional ?filter=unread, POST /notices/{id}/read, POST /notices/read-all; retains read flags in memory, loads/stores one shared_preferences JSON map and checks write success before updating server memory. Inject durations/storage/connectivity for deterministic tests. Real connectivity_plus returns offline only when no transports; don't call real backend. Single save delay 650ms. 12 fixtures including five brief examples, correct Bangla rendering.

`lib/bootstrap.dart`: `Future<NoticesRepository> createNoticesRepository(SharedPreferences preferences)` composition importing data (UI main may import bootstrap, not screens). Foundation chooses concrete class names internally. No UI-owned files.

## State child ownership

`lib/features/notices/presentation/notices_controller.dart`, `.g.dart`, `notice_board_state.dart`, test/state/**, docs/tdd-state.md only. Import domain/providers.dart. Define generated keepAlive `@Riverpod(keepAlive: true) class NoticesController extends _$NoticesController` with synchronous `NoticeBoardState build()` returning initial state. UI triggers `.load()` once via initState/postframe. Export generated `noticesControllerProvider`.

`NoticeBoardState`: immutable regular Dart object, constructor defaults: List<Notice> notices=const [], bool isLoading=false, bool hasLoaded=false, bool isRefreshing=false, bool isSaving=false, bool unreadOnly=false, String? expandedId, NoticeFailureKind? loadError, int saveErrorToken=0, NoticeFailureKind? saveError. copyWith supports clearing nullable values. Getters int unreadCount, List<Notice> visibleNotices (all or unread plus expandedId pinned even when read), bool hasSaveRetry. Controller methods:
`Future<void> load(); Future<void> refresh(); void setUnreadOnly(bool value); Future<void> toggleExpanded(String id); Future<void> markAllRead(); Future<void> retrySave(); void clearSaveError(); void failNextLoad(); void failNextSave(); Future<void> setEmptyResponse(bool value); Future<void> resetFixtures(); bool get emptyResponse;`
Read mutations serialize/reject competing save calls; duplicate open taps while save pending must not collapse. Existing read cards can expand/collapse. Track failure affected IDs/operation, retry only that intent; save error token increments per failed operation for snackbar event. Refresh cannot stale-overwrite save. Keep expanded card after save rollback. Clear saveError after retry success; filter change clears pinned expandedId. load initial only; refresh preserves old content/error. reset refreshes from fixtures. Tests with fake repository (explicitly label fake), TDD evidence.

## UI/app child ownership

lib/main.dart, lib/app/**, lib/core/**, all lib/features/notices/presentation/** EXCEPT controller/state files above, assets/translations/**, assets/fonts/**, test/widgets/**, integration_test/**, docs/tdd-ui.md, docs/design.md. Do not edit pubspec/platform/data/domain/controller. Integration can wait until parent copies foundation. Build against contract.

main: WidgetsFlutterBinding.ensureInitialized, EasyLocalization.ensureInitialized, SharedPreferences.getInstance, createNoticesRepository, ProviderScope override, EasyLocalization en/bn saved locale, root app. Providers for saved appearance use SharedPreferences override (own app preferences injection); root app supports theme mode and GoRouter route /. Screens import domain/presentation only, never data. Preferences sheet for language/theme; debug sheet controls (clearly labeled, debug/profile optional) delegates mock controls through controller. Disable writes/refresh while pending. Listen saveErrorToken to show localized rollback snackbar Retry; no raw errors. Add stable keys to ALL interactive actions and states for testing: notice-n_001 etc, filter-all, filter-unread, mark-all-read, preferences, debug-controls, fail-next-load, fail-next-save, empty-response, reset-fixtures, retry-load, retry-save, state-loading, state-empty, state-error. Time localize without invented dates. Screen-reader state and unread text are localized.

Use cyan/ink polished Mobbin-informed design (sources in specification), bundled NotoSansBengali font (download official font + license; no network fonts at runtime), light/dark, large text, animation respects disabled animations. Translation keys may be chosen internally. Widget tests override repository/bootstrap not real plugins, test UI states, expansion, localization, dark theme, text scaling. Supply deterministic phone integration journeys if useful; do not fabricate evidence. README owned parent, not UI child.

## Parent

Owns contracts/docs specification, README, AI prompt log, integration of files, independent review/checks, evidence/scripts, signing commits and delivery. Children record actual changes and red/green outputs and report blockers. No cross-ownership edits.
