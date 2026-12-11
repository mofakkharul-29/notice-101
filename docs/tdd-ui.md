# UI TDD log (UI/app worktree `build/ui`)

SDK: `/Users/rafsun/fvm/versions/3.50.3/bin` (Flutter 3.50.3 stable, Dart 3.14.3; `flutter --version` reports framework revision 493b58a7f9).

## Phase 1: initial build, not test-first

The first UI pass was **not** test-first. In that session every Flutter/Dart call (`flutter --version`, `dart format`) returned "This command requires approval" and was never approved. The worktree also had no pubspec, domain or controller. So the widget tests and the UI were written together against `contracts/notices.md`, with no RED observed. That limitation stands. Nothing in this file claims a failing-first run for that original behaviour.

## Phase 2: parent integration review (prompt 07)

By this point the parent had copied the integrated foundation, domain, data and state sources into this worktree as read-only context. Only `test/widgets/**` tests exist here: the data and state test suites were not copied, so the counts below are UI tests only.

### Baseline before any change

```
$ flutter pub get && dart run build_runner build
  Built with build_runner/aot in 33s; wrote 7 outputs.
$ flutter analyze
  21 issues found.
    20 × info • 'package:flutter/material.dart' is deprecated … Use package:material_ui/material_ui.dart instead … • deprecated_member_use
     1 × info • The import of 'package:flutter/material.dart' is unnecessary … • test/widgets/notice_board_states_test.dart:1:8 • unnecessary_import
$ flutter test test/widgets
  00:02 +19: All tests passed!
```

The suite passed, but it printed a missed-tap warning ("To make this warning fatal, set WidgetController.hitTestWarningShouldBeFatal to true"). That warning was the 2× false positive.

### 1. material_ui migration (lint fix, no behaviour change)

- All owned imports of `package:flutter/material.dart` now import `package:material_ui/material_ui.dart` instead. The unnecessary import in `notice_board_states_test.dart` was removed.
- No lints were suppressed.
- `material_ui` 1.13.0 is a separate copy of Material. easy_localization's `context.localizationDelegates` bundles the deprecated `flutter_localizations` Material delegate, which material_ui widgets cannot read. `NoticeApp` therefore passes `EasyLocalization.of(context)!.delegate` plus material_ui's `GlobalMaterialLocalizations.delegates`; the installed source shows these include Cupertino, Material and Widgets, with Bangla supported.

Result:

```
$ flutter analyze
  1 issue found.   (the unnecessary_import above, fixed next)
$ flutter test test/widgets
  00:02 +19: All tests passed!
```

### 2–5. New behaviour: genuine regression RED → GREEN

Test changes made before any implementation change:
- `test/widgets/flutter_test_config.dart` sets `WidgetController.hitTestWarningShouldBeFatal = true` for every test under `test/widgets/`.
- `localization_theme_a11y_test.dart` (2× test) now also asserts that the body really expands. The tap was left without scrolling at this stage.
- New `test/widgets/review_regressions_test.dart` covers:
  - `HH:mm:ss` time in English and with Bangla digits
  - every real fixture category (`classes`, `exams`, `general`, taken from `assets/data/notices.json`) in en and bn
  - reset-busy disabling

**RED** (actual output, trimmed to the failure lines):

```
$ flutter test test/widgets/review_regressions_test.dart test/widgets/localization_theme_a11y_test.dart
supplied HH:mm:ss publishedAt is shown as a localized time English
  Expected: exactly one matching candidate
    Actual: _TextWidgetFinder:<Found 0 widgets with text "9:45 AM": []>
supplied HH:mm:ss publishedAt is shown as a localized time Bangla digits
    Actual: _TextWidgetFinder:<Found 0 widgets with text "৯:৪৫": []>
every real fixture category is localized classes (en/bn)
    Actual: _TextWidgetFinder:<Found 0 widgets with text "Classes": []>
every real fixture category is localized classes (bn)
    Actual: _TextWidgetFinder:<Found 0 widgets with text "ক্লাস": []>
large Bangla text (2x) lays out without overflow
  Finder specifies a widget that would not receive pointer events.
  A call to tap() with finder "… InkWell-[<'notice-n_001'>] …" derived an Offset (Offset(180.0, 819.5))
  that would not hit test … Offset(180.0, 819.5) is outside the bounds of the root of the render tree,
  Size(360.0, 780.0). … size: Size(326.0, 789.0)
reset busy (isRefreshing) visibly disables writes and mock mutations, not filters or preferences
  Expected: null
    Actual: <Closure: () => void>
  unread card
00:02 +10 -6: Some tests failed.
```

Implementation:
- **Time** (`lib/core/localization.dart`): a supplied `HH:mm` or `HH:mm:ss` is formatted with `MaterialLocalizations.formatTimeOfDay`, as a time only with no date attached. Seconds are dropped and out-of-range values fall back to the raw string. Full ISO timestamps are still shown as date · time; anything else is shown as provided.
- **Categories:** `classes` and `class` map to the new `category.classes` key ("Classes" / "ক্লাস"), with a `class_outlined` icon. `exams` and `general` were already mapped.
- **Reset busy:** while `isRefreshing || isLoading`:
  - the screen disables every card tap and Mark all read;
  - the debug sheet disables `fail-next-load` and `fail-next-save` (it already disabled empty-response and reset).
  - Filters and preferences stay enabled.
- **2× test:** the test now:
  - scrolls the card into view with `ensureVisible`;
  - asserts it is hit-testable, then taps (a miss is fatal);
  - asserts that the Bangla body text appears and the body rect lies within the 360×780 screen;
  - scrolls back up with `scrollUntilVisible` before tapping Preferences.
- **Card layout:** the 2× RED showed a collapsed card 789dp tall, taller than the 780dp screen. The trailing "New" badge column was narrowing the title. The badge now sits in the metadata line (New · category · time). A throwaway probe test, deleted after use, measured the 2× Bangla collapsed card at **505dp** (previously 789dp).

**GREEN:**

```
$ flutter test test/widgets/review_regressions_test.dart
00:01 +9: All tests passed!
$ flutter test test/widgets/localization_theme_a11y_test.dart
00:01 +7: All tests passed!
```

An intermediate run of the 2× test failed with `Bad state: No element` from `ensureVisible(preferences)`: the scrolled-away header had been unbuilt. That was fixed with `scrollUntilVisible` upward, as described above.

### 6. Phone journey (`integration_test/notice_board_journey_test.dart`)

- Added helpers:
  - `scrollToTop` jumps the list to the top before tapping header, filter or Mark all controls.
  - `scrollToCard` scrolls from the top with `scrollUntilVisible` until the card's centre is hit-testable.
  - `tapCard` and `tapTopControl` use those helpers before tapping.
- `pullToRefresh` scrolls to the top first.
- `hitTestWarningShouldBeFatal = true`.
- It compiles under `flutter analyze`. **Not executed**: workers may not use ADB, and the parent runs it on the phone.

### Final verification (same sequence as `.github/workflows/flutter.yml`)

```
$ flutter pub get
$ dart run build_runner build
  Built with build_runner/aot in 6s; wrote 2 outputs.
$ dart format --output=none --set-exit-if-changed .
  Formatted 42 files (0 changed) in 0.10 seconds.   exit=0
$ flutter analyze
  No issues found! (ran in 6.0s)
$ flutter test
  00:02 +28: All tests passed!     (UI widget tests only; data/state tests are not in this worktree)
```

## Phase 3: phone review fixes (prompt 10)

### Phone failure (reported by the parent; I did not run it, since workers may not use ADB)

`flutter test integration_test/notice_board_journey_test.dart -d c4ce0fdf` failed in `openDebugSheetAndTap` (reset scenario) with this GoRouter assertion: "You have popped the last page off of the stack, there are no pages left to show".

The cause:
- The Reset tile pops its own sheet.
- 200ms later the outgoing sheet is still in the tree because it is animating out.
- The helper then called `Navigator.of(sheetElement).pop()`, which removed the GoRouter root page.

### RED (actual output)

The journey's old helper logic was moved **unchanged** into `integration_test/support/sheet_dismissal.dart` (`tapSheetControlAndClose`). New tests were added before the fix:
- `test/widgets/sheet_dismissal_regression_test.dart` (reset, a control that keeps the sheet open, and a language switch)
- header subtitle assertions in `notice_board_states_test.dart`

```
$ flutter test test/widgets/sheet_dismissal_regression_test.dart test/widgets/notice_board_states_test.dart
You have popped the last page off of the stack, there are no pages left to show
… reset auto-closes the sheet; helper must not pop the board [E]
Expected: no matching candidates
  Actual: _TextWidgetFinder:<Found 1 widget with text "Getting the latest notices": [
… offline first-load failure explains the connection [E]
… first-load error header is error-aware; Retry shows loading [E]
… a control that keeps the sheet open is closed exactly once [E]
… language switch inside preferences, then close once [E]
00:01 +5 -5: Some tests failed.
```

The last two failures were a cascade from the first test's assertion. Run alone, each passed (`--plain-name "closed exactly once"` → `+1: All tests passed!`, and the same for `"language switch"`). So the language branch did not reproduce the double pop. It now uses the route-aware helper anyway.

### Fix

- **Helper:**
  - It captures the sheet's own `ModalRoute` before tapping.
  - It pops only if `route.isCurrent`, and through `route.navigator`, never by context.
  - It then waits until `route.isActive` is false and the sheet widget has left the tree, failing on timeout.
  - The journey uses this helper for every debug-sheet action and to close Preferences after the language switch.
  - The locale is captured as a value: no element is kept across the locale rebuild.
- **Header:** after a first-load failure (`!hasLoaded && loadError != null && !isLoading`) the subtitle reads:
  - "No notices loaded yet" / "এখনও কোনো নোটিশ লোড হয়নি"
  - or, when offline, "Offline · no notices loaded yet" / "অফলাইন · এখনও কোনো নোটিশ লোড হয়নি"

  Loading ("Getting the latest notices"), the empty state and the loaded subtitles are unchanged. A Retry shows the loading subtitle again.

### GREEN and final checks (actual output)

```
$ flutter test test/widgets/sheet_dismissal_regression_test.dart
00:01 +3: All tests passed!
$ flutter test test/widgets/notice_board_states_test.dart
00:01 +7: All tests passed!
$ dart run build_runner build
  Built with build_runner/aot in 6s; wrote 0 outputs.
$ dart format --output=none --set-exit-if-changed .
  Formatted 44 files (0 changed) in 0.10 seconds.   exit=0
$ flutter analyze
  No issues found! (ran in 5.1s)
$ flutter test
00:02 +32: All tests passed!      (UI widget tests only)
```

The phone journey has **not** been re-run here; the parent will rerun it.

### Delivery helper `scripts/publish_github.py` (stdlib only)

- **Default:** dry run.
- **Transport:** `composio proxy --toolkit github --account github_refind-kalong`.
  - No tokens are read; `gh`/`git push` and global credentials are never used.
  - GETs use `stdin=DEVNULL` and are retried up to 3 times.
  - Writes send JSON through `-d -` and are attempted once; a failed or timed-out write is never retried.
  - Responses are parsed and only selected fields are printed (login, full_name/private, SHAs). Errors print a redacted, truncated `message` only.
- **Local checks:**
  - It must run from the repository root.
  - The repository must use SHA-1 objects.
  - `origin` must be `github.com/mofakkharul-29/notice-101`.
  - Files come only from `git ls-tree -r -z --full-tree <ref>`, so untracked files are never seen.
  - Symlinks, submodules, unusual modes, `.git`/`build`/`.dart_tool`/… paths and secret-like files abort the run.
- **Remote checks, before any write:** the login must be `mofakkharul-29` and the repository must be `mofakkharul-29/notice-101` with `private=true`. It then reads `main` → its commit → its recursive tree.
- **`--publish` steps:**
  1. Upload base64 blobs for binary or large changed files, verifying each returned sha.
  2. POST the full exact tree (no `base_tree`): unchanged files are reused by path+sha and changed UTF-8 files are sent inline. The returned tree sha must equal the local tree sha, otherwise it stops before creating a commit.
  3. Create the commit with parent = remote `main` and author/committer Mofakkharul Islam &lt;mofakkharulislam29.info@gmail.com&gt;, keeping the local dates.
  4. PATCH `refs/heads/main` with `force:false`.
  5. Read back the branch SHA and tree, exiting with code 3 on mismatch. A failed readback is reported and the writes are not repeated.
- **Not Verified:** the remote commit has a different parent from the local signed commit, so no signature is attached and GitHub will not show it as "Verified". The tree is identical by SHA.
- **Never done:** force pushes, deletions, tags or releases.

Verification run in this worktree:
- `python3 -I scripts/publish_github.py --self-test` → `Ran 8 tests … OK`. These are offline tests: a temporary git repo and a fake transport, with no side effects.
- `--local-only` on HEAD `d5bf97b` → `plan: 7 files, 0 reused, 7 inline text, 0 binary blob uploads`, no GitHub calls.
- I did **not** run the networked dry run or `--publish`.
- Before writing the parser, I made one read-only probe, `composio proxy https://api.github.com/user` with the required account. Only the response's key names and types were printed. It showed that the proxy prints the raw GitHub JSON body on stdout.

Usage (parent):

```sh
python3 scripts/publish_github.py                       # dry run of HEAD
python3 scripts/publish_github.py --ref <sha>           # dry run of a commit
python3 scripts/publish_github.py --publish [--message "…"]
```

## Phase 4: snackbar readiness (prompt 12)

### Phone failure (reported by the parent)

The journey now gets past reset and reading, then fails at line 166: `expect(find.byKey(retrySave).hitTestable(), findsOneWidget)` found 0. `pumpUntilFound` returned as soon as the snackbar mounted, which is before its entrance animation makes Retry tappable.

### Host probe (temporary test, deleted after use)

A pump every 16ms after a forced save failure showed the race:

| Time after mount | Retry mounted | Retry hit-testable |
|---|---|---|
| 0–112 ms | yes | no |
| 128 ms onward | yes | yes |

### RED

- A new shared helper, `integration_test/support/readiness.dart` (`pumpUntilReady`), was written first with the old "found" semantics.
- The new `test/widgets/snackbar_readiness_regression_test.dart` drives it.
- A first run failed at line 25 because of my own test setup: one pump does not mount the snackbar. I fixed the setup (pump until mounted, as the journey does) before the real RED.

```
Expected: exactly one matching candidate
  Actual: _HitTestableWidgetFinder:<Found 0 widgets with key [<'retry-save'>] …
snackbar_readiness_regression_test.dart:32:5
00:01 +0 -1: Some tests failed.
```

### Fix → GREEN

- `pumpUntilReady` now waits for `finder.hitTestable()`.
- The regression test asserts that Retry is mounted but not hit-testable at mount, then hit-testable after the wait. It keeps the rollback assertions (body open, "3 unread") and the Retry assertions (2 save calls, "2 unread", body still open).
- The journey uses `pumpUntilReady` before tapping:
  - Retry (the existing `hitTestable` assertion is kept);
  - each Mock controls sheet control;
  - the Bangla language segment.
- Other taps already wait for readiness: cards via `scrollUntilVisible` on the hit-testable centre, and header controls after `scrollToTop`.
- No product, data or state code changed. The delivery helper is unchanged.

```
$ flutter test test/widgets/snackbar_readiness_regression_test.dart
00:01 +1: All tests passed!
$ dart format --output=none --set-exit-if-changed .
Formatted 46 files (0 changed) in 0.10 seconds.   exit=0
$ flutter analyze
No issues found! (ran in 5.0s)
$ flutter test
00:03 +33: All tests passed!      (UI widget tests only)
```

The phone journey has not been re-run here; the parent will rerun it.

## Parent commands for the phone

```sh
flutter test integration_test/notice_board_journey_test.dart -d c4ce0fdf
```
