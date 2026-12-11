# Notice 101

A single-screen English/Bangla student notice board built with Flutter and Riverpod. All notices and API responses are fictional and local; no backend or API keys are required.

## Run

Pinned toolchain: **Flutter 3.50.3 stable / Dart 3.14.3**. Use [FVM](https://fvm.app) to avoid changing another project's SDK:

```sh
fvm install 3.50.3
fvm use 3.50.3
fvm flutter pub get
fvm dart run build_runner build
fvm flutter run -d <android-device-id>
```

Android needs a compatible JDK and an installed Android SDK. Use a process-local `JAVA_HOME` if your default Java is incompatible; do not change global Flutter/Java settings just for this app. The assessment test phone is `c4ce0fdf`. No phone reset or account is necessary.

## Checks

```sh
fvm dart run build_runner build
fvm dart format lib test integration_test
fvm dart format --output=none --set-exit-if-changed lib test integration_test
fvm flutter analyze
fvm flutter test
fvm flutter build apk --debug
```

Generated Riverpod and Freezed sources are committed for inspection. `pubspec.lock` pins the resolved packages. Phone execution is separate from widget/unit tests; see [verification](docs/verification.md) for actual status, not assumptions.

## Architecture

- `features/notices/domain`: immutable Freezed notice model, repository contract and injection boundary.
- `features/notices/data`: Dio local mock adapter, JSON fixtures, connectivity simulation input and local read-flag storage.
- `features/notices/presentation`: generated Riverpod controller, immutable state and UI. Screens never import the data layer.
- `bootstrap.dart`: composition root connecting data implementations to domain contracts.
- `app` / `core`: GoRouter, preferences, localization, theme tokens and offline fonts.

Required libraries: `flutter_riverpod`, `riverpod_annotation`/`riverpod_generator`, `go_router`, `dio`, `freezed`, `easy_localization`. Local persistence uses `shared_preferences`; transport availability uses `connectivity_plus`.

## Behavior and decisions

- Fetch delay is **five seconds**, choosing the explicit loading acceptance criterion over the brief's contradictory half-second appendix.
- Twelve bilingual notices extend the five supplied examples. PDF extraction artifacts in Bangla are normalized for legibility; no real student data.
- Opening expands inline and immediately reduces the unread count. Unread is indicated by weight and a localized New badge as well as surface treatment.
- In the Unread filter, a notice stays visible while expanded after becoming read. Collapse or leaving the filter removes it; opening never navigates to a detail screen.
- Read and read-all operations are optimistic. Persistence must succeed before the mock API acknowledges a save. Failure restores affected read flags and offers friendly Retry without closing the body.
- Concurrent save actions are guarded. Refresh must not replace optimistic flags with an older snapshot.
- Successful read flags survive process restarts and subsequent mock fetches.
- Airplane mode / no active network transport causes simulated load/save failure. This is **not a remote internet reachability check**. Reconnecting permits Retry. No request is sent to a real API.
- Preferences expose English/Bangla and System/Light/Dark. Fonts are bundled for offline use.
- Debug mock controls provide next-load failure, next-save failure, empty response and fixture reset, without random errors or source edits.

## UI references

The [specification](docs/specification.md) and [design rationale](docs/design.md) identify adopted Mobbin patterns: Deel inbox hierarchy/filter counts, monday.com unread treatment, IKEA inline accordion, Garmin caught-up empty state, and PayPal retry feedback. These iOS references are adapted to Android; no copied navigation, extra tabs or unrelated product flows.

## Evidence

Verified by the parent: **148 automated tests**, clean analyzer/format checks, Android APK build/install, and a **passing real-phone integration journey** on `c4ce0fdf`. [Full verification and limitations](docs/verification.md).

- [30-second phone recording](evidence/final/demo-30s.mp4)
- [English/dark inbox](evidence/final/english-dark-list.png)
- [Bangla/light expanded notice](evidence/final/bangla-light-expanded.png)
- [Save failure and Retry](evidence/final/save-failed-rollback.png)
- [Loading](evidence/final/loading-skeleton.png), [empty](evidence/final/empty-notices.png), [caught up](evidence/final/unread-caught-up.png), [offline error](evidence/final/offline-load-error.png)

Automated tests use local mock/fake repositories, not a live backend. Real TalkBack navigation and physical large-font testing remain unverified; automated large-text/semantics tests pass.

## Scope cuts and next steps

Deferred optional bonuses: category filtering, swipe read/unread with Undo, attachment links. No login, real server, notifications, student accounts, analytics or production publishing.

With more time: broader device/accessibility testing including TalkBack, storage migration and disk-failure instrumentation, richer locale/date formats once actual dates exist, and optional swipe/undo after proving operation ordering. This assessment intentionally keeps the primary loop small.

## AI usage

AI was used for implementation, UI reference research and code review. **All implementation/review prompts appear sequentially in [one file](docs/ai-prompts.md)**; the [AI usage log](docs/ai-usage.md) explains orchestration, corrections and TDD limitations. Three isolated Claude Code workers use Opus (`claude-opus-5-5`), medium effort; a separate parent reviews source and independently runs checks/device tests. Worker summaries are not verification. TDD evidence and any limitations are recorded in `docs/tdd-*.md`.

The submitter should read [the specification](docs/specification.md), [shared contracts](contracts/notices.md), implementation, tests and design rationale to explain every submitted file and decision.
