# Parent execution log

## Integrated snapshot — first pass

- Flutter 3.50.3 stable / Dart 3.14.3 observed after FVM install; global default unchanged.
- Parent `flutter pub get`: pass.
- Parent `dart run build_runner build --delete-conflicting-outputs`: pass, 7 outputs; warning that flag is removed. Follow-up uses `build` only.
- Parent `flutter analyze`: FAIL, 21 informational issues, principally Flutter 3.50 Material package migration. Sent to UI worker; not waived.
- Parent `flutter test`: PASS, 108 tests. One large-text widget tap missed its target and still passed: coverage defect sent to UI worker, not counted as proven interaction.
- Parent `JAVA_HOME=...jdk-17... flutter build apk --debug`: PASS, assembleDebug 27.4s; APK installed using `adb install -r` on c4ce0fdf (Android 14).

## Exploratory physical-phone observations (pre-final-review build)

These screenshots show an intermediate integrated build. Category labels/time formatting are under review; final evidence will be distinguished.

- Dark theme loaded real local mock data: 6 initial unread.
- Inline open n_001: count immediately 5; after save body shown and 'Marked as read'.
- Force-stop/relaunch after completed save: first card still read and count 5 (`05-expanded-saved-dark.png`, `06-restart-persistence.png`).
- Airplane-mode cold start: friendly 'You're offline' with Try again observed (`08-offline-error.png`). First attempt captured skeleton too early; do not label that screenshot an error.
- Reconnected and tapped Try again: list returned (`09-reconnect-retry.png`). Airplane mode restored to 0, wifi_on 1, mobile_data 1, matching baseline.
- Deterministic fail-next-save on n_003: expanded body retained, New badge restored, count 5, 'Not saved yet. Still unread.' and friendly Retry snackbar (`11-save-rollback.png`).
- Save Retry success screenshot `12-save-retry-success.png` captured; pending visual confirmation before marking verified.

Raw `01-loading.png` is native Flutter splash, not five-second skeleton proof. `02-list-light.png` is actually dark skeleton; naming is historical, not a claim. Measured skeleton proof and final curated filenames still needed.


## Parent second pass

- Migrated Material UI, category/time localization and strengthened large-text test integrated.
- Parent codegen and format check: PASS (52 files, zero format changes).
- Parent `flutter analyze`: PASS, No issues found.
- Parent `flutter test`: PASS, 117 tests with no missed-tap warning.
- Parent rebuilt and installed the ordinary APK and visually reviewed updated English dark and Bangla light screens. Fixture categories and time digits are now localized; first Bangla notice expands and saves (6 -> 5 unread). Curated images are in evidence/final/.
- Parent real-device integration journey: FAIL after build/install. The five-second skeleton assertion completed, then the reset helper double-popped an already-closing modal and hit GoRouter's last-page assertion. Worker follow-up prompt10 requires route-lifecycle fix and regression test. This is not a passing phone suite.
- Independent read-only review found Retry-during-another-save can dismiss snackbar and drop the retry. State follow-up prompt09 queues/deduplicates intent, pending independent rerun.
- Data review fixed API response shapes; material_ui dependency removal was rejected as an integration error because UI actually imports it. Prompt11 restores dependency and corrects false test assumption.

Exploratory raw screenshots (including splash and an accidental launcher capture) were moved outside the repository to the profile scratch directory; they will not be submitted. Curated final evidence contains only this app.
