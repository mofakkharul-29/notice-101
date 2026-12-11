# TDD log — foundation/data worker

Worker: foundation/data child (Claude Code, claude-opus-5-5). Date 2026-12-11.
Every command below was actually run in this worktree with
`export PATH="/Users/rafsun/fvm/versions/3.50.3/bin:$PATH"` (Flutter 3.50.3
stable, Dart 3.14.3, confirmed by `flutter --version`). Results are quoted
from real output (trimmed). Nothing here was observed on a phone; all tests
are host-side `flutter test` runs against the local mock. FAKE test doubles
are labeled as such in the test files.

## Setup (not TDD)

- `flutter create --platforms android --project-name notice_101 --org com.mofakkharul .`
  → "Wrote 35 files". Stock `lib/main.dart`, `test/widget_test.dart` and the
  generated `README.md` (parent-owned) were deleted; docs/contracts untouched.
- `flutter pub add flutter_riverpod riverpod_annotation go_router dio freezed_annotation json_annotation easy_localization shared_preferences connectivity_plus`
- `flutter pub add dev:riverpod_generator dev:freezed dev:json_serializable dev:build_runner 'dev:integration_test:{"sdk":"flutter"}'`
  (first attempt with `--dev` flag failed with pub usage output; rerun with
  `dev:` prefixes succeeded).
- `flutter pub outdated` → all direct deps latest except `cupertino_icons`
  (1.0.9 → 2.0.0 resolvable); `flutter pub add cupertino_icons:^2.0.0`,
  `flutter pub upgrade`.
- Later for tests: `flutter pub add dev:fake_async dev:shared_preferences_platform_interface`.
- Resolved: flutter_riverpod ^3.5.0, riverpod_annotation ^4.0.8,
  go_router ^18.2.0, dio ^5.11.1, freezed_annotation ^3.1.0,
  json_annotation ^4.12.0, easy_localization ^3.0.8,
  shared_preferences ^2.5.6, connectivity_plus ^7.3.2; dev riverpod_generator
  ^4.0.10, freezed ^4.0.3, json_serializable ^6.15.2, build_runner ^2.17.1,
  fake_async ^1.3.3, shared_preferences_platform_interface ^2.4.2,
  flutter_lints ^6.0.0, integration_test (sdk). `material_ui` ^1.1.0 is from
  the 3.50 template and kept.

## Slice 1 — Freezed `Notice`

- RED: `flutter test test/domain/notice_test.dart` →
  `Error: Undefined name 'Notice'.` … `Some tests failed.`
- Implemented `lib/features/notices/domain/notice.dart`.
- `dart run build_runner build` → "Built with build_runner/aot in 29s; wrote 3 outputs."
- GREEN: same test → `+3: All tests passed!`

## Slice 2 — `NoticeFailure` / `NoticesRepository`

- RED: `flutter test test/domain/notices_repository_test.dart` →
  `Error when reading 'lib/features/notices/domain/notices_repository.dart': No such file or directory`
- GREEN after implementation → `+3: All tests passed!`

## Slice 3 — `noticesRepositoryProvider`

- RED: `flutter test test/domain/providers_test.dart` →
  `Undefined name 'noticesRepositoryProvider'.`
- GREEN → `+2: All tests passed!`

## Slice 4 — twelve bilingual fixtures

- RED: `flutter test test/data/notice_fixtures_test.dart` →
  `Method not found: 'loadNoticeFixtures'.`
- Implemented `data/notice_fixtures.dart` and `assets/data/notices.json`
  (five supplied notices verbatim with normalized Bangla + seven fictional).
- GREEN → `+5: All tests passed!`

## Slice 5 — atomic SharedPreferences read-flag map

- RED: `flutter test test/data/read_flag_storage_test.dart` →
  `Method not found: 'SharedPreferencesReadFlagStorage'.`
- GREEN → `+6: All tests passed!` (includes a FAKE rejecting platform store:
  write returns false and the cache is re-synced so no unsaved flag is read).

## Slice 6 — connectivity input

- RED: `flutter test test/data/connectivity_input_test.dart` →
  `Method not found: 'isOfflineTransports'.`
- GREEN → `+5: All tests passed!`

## Slice 7 — Dio mock API + repository

- RED (compile): `flutter test test/data/dio_notices_repository_test.dart` →
  `'DioNoticesRepository' isn't a type.`
- Implemented fetch route only (`GET /notices`, `?filter=unread`, 5 s delay,
  offline, one-shot load failure, empty response).
- Intermediate RED for save behaviour: same command → `+10 -12: Some tests failed.`
  (all fetch/default tests pass; all markRead/markAllRead/reset tests fail).
- Implemented `POST /notices/{id}/read`, `POST /notices/read-all` (650 ms,
  persist full map first, update memory only after successful write,
  serialized mutations) and `reset`.
- GREEN: same command → `+22: All tests passed!`
- Mutation check of the serialization lock: temporarily replaced
  `_serialized(() => _save(segments[1]))` with `_save(segments[1])` and ran
  `flutter test test/data/dio_notices_repository_test.dart --plain-name 'concurrent saves'`
  → **passed** (test was too weak: the fake's writes completed in
  microtasks, so no interleaving). Strengthened the FAKE storage with a 20 ms
  write latency, reran the mutation → `Expected: true Actual: <false>` …
  `Some tests failed.`; restored the lock → `+1: All tests passed!`.

## Slice 8 — `createNoticesRepository` bootstrap

- RED: `flutter test test/data/bootstrap_test.dart` →
  `Error when reading 'lib/bootstrap.dart': No such file or directory`
- GREEN → `+2: All tests passed!` (uses the real default
  `PlatformConnectivityInput`; without a plugin in the test host it degrades
  to online).

## Final checks (this worktree, data/domain scope)

- `dart run build_runner build --delete-conflicting-outputs` → "wrote 1 output."
- `dart format lib test` then `dart format --output=none --set-exit-if-changed lib test` → exit 0.
- `flutter analyze` → first run: 1 info `prefer_initializing_formals`
  (notices_mock_api.dart); fixed; rerun → `No issues found!`
- `flutter test test/data test/domain` → `+48: All tests passed!`
- Android: `JAVA_HOME=/Library/Java/JavaVirtualMachines/jdk-17.jdk/Contents/Home flutter build apk --debug -t /tmp/notice101-probe/probe_main.dart`
  using a temporary probe entrypoint outside the repo (only calls
  `createNoticesRepository`; deleted afterwards) because `lib/main.dart` is
  UI-owned → `✓ Built build/app/outputs/flutter-apk/app-debug.apk`.
  `aapt2 dump badging` → package `com.mofakkharul.notice101`, label
  `Notice 101`, targetSdk 36. During this build Gradle auto-installed
  Android SDK Build-Tools 36.0.0 into `~/Library/Android/sdk` (its license
  was already accepted on this machine; license files unchanged). This is
  not a build of the real app.

## Not exercised

No phone install, real connectivity_plus behaviour on device, or process
death on device. 5 s / 650 ms timings verified with fake_async only.

## Review follow-up (docs/prompts/06-data-review.txt)

All commands run in this worktree with the pinned SDK on PATH. Host-side
mock tests only; none of this is live backend validation.

### Finding 1 — mock endpoint response bodies

- New adapter-level test `test/data/notices_mock_api_test.dart` (raw Dio
  requests against `NoticesMockApi`, injected fixed clock, FAKE storage).
- RED (compile): `flutter test test/data/notices_mock_api_test.dart` →
  `Error: No named parameter with the name 'clock'.`
- Added only the injectable `clock` parameter, reran → behaviour RED
  `+2 -7: Some tests failed.` (all GET/POST body-shape tests failed; storage
  error body and local 404 already passed).
- Fix: `GET /notices` → `{"server_time": <mock clock UTC ISO-8601>, "notices": [...]}`;
  `POST /notices/{id}/read` → `{"id": id, "is_read": true}`;
  `POST /notices/read-all` → `{"updated": <flags changed by this save>}`.
  Notices still carry only their provided `published_at` strings.
- GREEN: same command → `+9: All tests passed!`; `flutter test test/data test/domain` → `+57: All tests passed!`

### Finding 4 — failures/reset preserve prior flags; no real network

- Added to `dio_notices_repository_test.dart`: failed read-all and failed
  single save keep earlier saved flags (memory + storage); failed reset keeps
  switches, memory and persisted flags; mock origin host ends in `.invalid`.
  Added to `read_flag_storage_test.dart`: a platform-rejected write/clear keeps
  the previously stored map (FAKE rejecting store seeded with prior data).
- First run: `flutter test test/data/read_flag_storage_test.dart test/data/dio_notices_repository_test.dart`
  → `+32 -1` — failure was a bug in my new reset test (it enabled write
  failure before its own setup save, `NoticeFailure(storage)` from `_post`).
  Rewrote that test; rerun → `+33: All tests passed!`. These are
  characterization tests: production code already behaved correctly, so no
  RED from production code exists. To prove they bite, temporary mutations
  (restored afterwards, verified by grep count 0):
  - memory updated before write in `_save` →
    `flutter test test/data/dio_notices_repository_test.dart --plain-name 'preserve previously saved'`
    → `+1 -2: Some tests failed.`
  - removed `_preferences.reload()` on failure →
    `flutter test test/data/read_flag_storage_test.dart` → `+5 -2: Some tests failed.`
  - restored → `flutter test test/data test/domain` → `+62: All tests passed!`
- Scan `grep -rnE "https?://|api[_-]?key|secret|token|password|Bearer" lib assets/data pubspec.yaml ...`
  → only `https://notice101.mock.invalid` (never contacted; adapter
  intercepts) plus template comment URLs. Main manifest has no INTERNET
  permission (template debug/profile manifests do, for tooling).

### Findings 2 & 3 — dependencies, label, assets, .gitignore

- Inspected Flutter 3.50.3: `packages/flutter/lib/material.dart` is
  `@Deprecated('Use package:material_ui/material_ui.dart instead. ... after v3.47.0-0.0.pre.')`
  but still shipped; the app template adds `material_ui` and `cupertino_icons`.
  Read-only scan of the parent integration tree: 20 imports of
  `package:flutter/material.dart`, none of `material_ui`, `cupertino_icons`
  or `CupertinoIcons`; none in this worktree either → both unused.
- New `test/data/foundation_config_test.dart`. RED:
  `flutter test test/data/foundation_config_test.dart` → `+2 -2: Some tests failed.`
  (template packages present; `.font-dl/` not ignored).
- Fix: `flutter pub remove material_ui cupertino_icons`; `.gitignore` adds
  `.font-dl/`. Generated `*.g.dart` / `*.freezed.dart` are not ignored (test
  asserts). Label `Notice 101` and id `com.mofakkharul.notice101` asserted.
  Fonts: UI uses FontLoader, so the `assets/fonts/` directory entry suffices;
  no `fonts:` family declared.
- GREEN: → `+4: All tests passed!`

### Final checks after follow-up

- `dart run build_runner build --delete-conflicting-outputs` → "wrote 3 outputs."
- `dart format lib test`; `dart format --output=none --set-exit-if-changed lib test` → exit 0.
- `flutter analyze` → 1 info `prefer_initializing_formals` (new `_clock`); fixed; rerun → `No issues found!`
- `flutter test test/data test/domain` → `+66: All tests passed!`
- `JAVA_HOME=/Library/Java/JavaVirtualMachines/jdk-17.jdk/Contents/Home flutter build apk --debug -t /tmp/notice101-probe/probe_main.dart`
  (temporary probe outside repo, deleted) → `✓ Built build/app/outputs/flutter-apk/app-debug.apk`;
  no SDK installs or license prompts this time. `aapt2 dump badging` →
  `com.mofakkharul.notice101`, label `Notice 101`, compile/target SDK 36.

## Correction (docs/prompts/11-material-dependency-correction.txt)

My earlier removal of `material_ui` was wrong: I checked only this worktree
and a parent-tree snapshot taken before the UI review migrated every Material
import to `package:material_ui/material_ui.dart` (Flutter 3.50 deprecates
`flutter/material.dart`). `material_ui` is a cross-owner dependency used by
UI. `cupertino_icons` removal is retained (unused).

- Test first: `foundation_config_test.dart` now asserts `material_ui: ^` IS
  present and `cupertino_icons` / the stale "Cupertino Icons" pubspec comment
  are absent. `flutter test test/data/foundation_config_test.dart` →
  `+3 -2: Some tests failed.` (material_ui missing; stale comment present).
- Fix: deleted the stale two-line Cupertino comment from pubspec;
  `flutter pub add material_ui` → `material_ui: ^1.13.0`, lock 1.13.0
  (latest; `flutter pub outdated` lists nothing newer); `flutter pub get`.
- GREEN: same test → `+5: All tests passed!`
- `dart format --output=none --set-exit-if-changed lib test` → exit 0;
  `flutter analyze` (this worktree) → `No issues found!`;
  `flutter test test/data test/domain` → `+67: All tests passed!`
- No UI source edited. Dependency-integration fix, no runtime behaviour change.
