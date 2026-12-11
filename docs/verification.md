# Verification and evidence

## Verdict

**Core assessment implemented and verified.** The parent independently executed the checks below, installed the ordinary debug APK, exercised the real phone, and reviewed captured images. All API behavior remains a **local mock**; no live backend/provider validation is claimed.

## Parent-run checks

- **PASS:** Flutter 3.50.3 stable / Dart 3.14.3 observed; FVM project pin, global Flutter default unchanged.
- **PASS:** `dart run build_runner build`; subsequent formatting check of all Dart files: 58 files, zero changes.
- **PASS:** `dart format --output=none --set-exit-if-changed .`.
- **PASS:** `flutter analyze` — **No issues found**.
- **PASS:** `flutter test` — **148 tests passed** (domain/data/state/widget tests; fake/local-mock cases labeled in source).
- **PASS:** `flutter test integration_test/notice_board_journey_test.dart -d c4ce0fdf` — **1 real-device journey passed**, 59 seconds of test execution after build/install. Uses actual bootstrap, local Dio mock adapter and real device storage.
- **PASS:** `flutter build apk --debug`; ordinary APK installed with `adb install -r`, package `com.mofakkharul.notice101`, activity `.MainActivity`.
- **PASS:** `python3 scripts/publish_github.py --self-test` — 8 offline delivery-tool tests. These fake GitHub responses are not remote delivery proof.
- **PASS:** [GitHub Actions source verification](https://github.com/mofakkharul-29/notice-101/actions/runs/48768813327), conclusion `success` for source commit `14088b36b1158faaf2df78f3eb63c05c76b75698`. Subsequent evidence/docs publication is verified separately by exact branch/tree readback.

The final tests include actual regression fixes for reset/refresh races, disposal, Retry during another save, localized fixture times/categories, large-text offscreen taps, double-popping a dismissing sheet, and snackbar entrance readiness. Initial state/UI implementation was not test-first; [AI usage](ai-usage.md) and `tdd-*.md` record that limitation honestly.

## Real Android evidence

Device: **OnePlus MT2111**, serial `c4ce0fdf`, Android 14, physical display 1080×2400. All images below are actual captures from that phone.

- **PASS:** initial skeleton remains visible during five-second fetch (device journey measures at least 4.5 seconds from first observed skeleton; mocked-time repository/widget tests assert the full configured five seconds). [Skeleton](../evidence/final/loading-skeleton.png).
- **PASS:** twelve fixtures, six initially unread; [English dark list](../evidence/final/english-dark-list.png).
- **PASS:** inline read updates count immediately; rapid double tap leaves expanded card open and does not duplicate saves. In Unread the now-read open notice stays pinned. [Pinned inline card](../evidence/final/unread-pinned-expanded.png).
- **PASS:** successful read survives force-stop/relaunch and refresh. Manually observed on the first integrated build; final ordinary APK also retained all-read flags through the offline cold-start/reconnect check.
- **PASS:** deterministic single-save failure restores unread status/count, retains body and offers friendly Retry; Retry succeeds. [Rollback](../evidence/final/save-failed-rollback.png). The device journey independently asserts this behavior.
- **PASS:** read-all failure restores only previously-unread flags; real offline read-all rollback/reconnect Retry observed during exploratory phone testing. State/data regression tests also cover this ordering. Read-all success is exercised in the final device journey and recording.
- **PASS:** [Caught up](../evidence/final/unread-caught-up.png) differs from [no notices yet](../evidence/final/empty-notices.png).
- **PASS:** fail-next-load during refresh preserves old content; final device journey asserts a friendly refresh error banner. First-load offline error and Retry exercised manually.
- **PASS:** actual airplane-mode cold-start produces [friendly offline error](../evidence/final/offline-load-error.png), not a raw exception; reconnect and Retry returns the [list](../evidence/final/reconnected-retry-success.png).
- **PASS:** [Bangla/light](../evidence/final/bangla-light-list.png), [expanded Bangla body](../evidence/final/bangla-light-expanded.png), and [appearance/language settings](../evidence/final/preferences-dark.png) visually reviewed. Language and light appearance survived force-stop/relaunch.
- **PASS (widget/source level):** large Bangla text at 2× expands within the test viewport; 48dp targets, semantics read/unread/expanded state and reduced-motion implementation checked. **BLOCKED on physical phone:** setting `font_scale` through ADB was denied by Android `WRITE_SETTINGS`; baseline remained 1.0, no permissions were elevated. Real TalkBack speech navigation is **not tested**.
- **PASS:** network baseline restored: airplane mode 0, Wi-Fi 1, mobile data 1. Fixture defaults restored for review; phone left with the installed ordinary APK, English/System appearance and six unread notices.

## Thirty-second recording

[Actual phone recording — MP4](../evidence/final/demo-30s.mp4)

`ffprobe` verifies **30.000000 seconds**, H.264, 720×1600, BT.709. The clip shows real inbox interactions, Unread filtering, deterministic save rollback/Retry, read-all/caught-up, and language/theme switching. No generated/mockup frames or invented state. Six sampled frames were visually reviewed; only the assessment app appears.

The phone's native `screenrecord` crashes with SIGSEGV, including `--help`. Recording instead used scrcpy 5.0.1 with audio, window, control and clipboard synchronization disabled. A 31.923-second raw capture was trimmed/re-encoded to 30 seconds; invalid Android color metadata was normalized for playback. Raw and exploratory material stays outside the repository.

## Delivery and environment notes

- Repository: **private** `mofakkharul-29/notice-101`; authenticated identity verified through the exact Composio account before each publication. No global Git credentials changed.
- Every commit uses `Mofakkharul Islam <mofakkharulislam29.info@gmail.com>`, no AI trailers. Local commits remain GPG-signed under existing configuration. Composio Git Data API creates remote commits with remote parents and explicit identity; they do **not** claim GitHub Verified signatures. The helper refuses a public/wrong-owner repository, force updates, secret-like tracked paths and tree mismatches, and reads back the exact resulting branch/tree.
- Android builds auto-installed Build-Tools 36.0.0 under an already-accepted license; no new license was accepted. scrcpy was installed via Homebrew for the recording fallback; Homebrew also upgraded its dependencies including ffmpeg, OpenSSL, libusb and codec libraries. These are host-tool changes, not application dependencies. The global Flutter/Java configuration and phone security permissions were not changed.
- README, design rationale, cuts/future work, [single-file sequential prompt log](ai-prompts.md), original prompt payloads and truthful TDD logs are included.
- No production deployment, public release, real API key, student data or billable service.

## Remaining limits

Optional category filters, swipe/undo and attachments are deferred. Android is the exercised platform; iOS is not built. Real TalkBack navigation and physical large-font testing need a manual device-settings pass; automated large-text/semantics coverage passes. SharedPreferences is sufficient for this assessment but is not claimed to be a power-loss-proof production database.
