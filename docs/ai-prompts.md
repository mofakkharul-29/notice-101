# AI implementation prompts

This file reproduces, verbatim, every numbered prompt file in `docs/prompts/` of the integrated repository, in numeric order. These are the actual task payloads dispatched to the isolated Claude Code CLI workers. Follow-up dispatches were sent with a short wrapper instructing the worker to read the corresponding numbered file and execute it, preserving its original ownership plus any explicit grant (as recorded in `docs/ai-usage.md`). No additional prompts have been invented and no model replies are included.

The index in `docs/ai-usage.md` covers prompts 01–12 and explains the observed orchestration and validation limitations.

## User build authorization (verbatim from docs/ai-usage.md)

> “Ok let’s build use sub agents to make it faster and you can review later”

> Additional instruction: “If possible use latest flutter”. Installed and observed Flutter 3.50.3 stable / Dart 3.14.3 using project-specific SDK, without altering global SDK.

## 01-data.txt

```plaintext
You are the foundation/data implementer for Notice 101. Read AGENTS.md, docs/specification.md, contracts/notices.md first. Implement ONLY Foundation/data child ownership exactly; no UI/controller changes, no commits/push/merge, no nested agents. Use Flutter 3.50.3 from /Users/rafsun/fvm/versions/3.50.3/bin; prepend PATH in commands. Start with flutter create Android scaffold, preserve docs and contracts, remove stock counter files. Resolve compatible latest dependencies including required codegen. Implement Freezed Notice/domain interfaces/provider injection, twelve bilingual fixtures, Dio mock API/repository with five-second fetch, atomic persistent read flags, one-shot failures and connectivity input, and bootstrap. Use vertical strict RED-GREEN TDD and record real commands/results in docs/tdd-data.md. Own only files in your ownership section. Other workers use the documented interfaces: do not rename them. Format code, run codegen and your focused tests; leave failures honestly documented. Download/setup Android build artifacts only if needed, never accept licenses or change global settings. Final report modified files, exact checks, remaining blockers. You may read other workers only if parent integrates them; never edit other paths.
```

## 02-state.txt

```plaintext
You are the Riverpod state implementer for Notice 101. Read AGENTS.md, docs/specification.md, contracts/notices.md first. Own ONLY State child files listed in contract. No commits/push/merge, no nested agents. Implement exactly the immutable NoticeBoardState and generated keepAlive NoticesController API described in contract, with optimistic single/read-all rollback, pinned expanded notice under Unread, meaningful retry intent, duplicate-action protection and refresh/write race safety. Foundation/domain scaffolding is being built in another isolated worktree; create no substitute domain/pubspec files. You may initially write tests and implementation against the explicit contract; if imports are unavailable, record compile blocked, not false RED/GREEN. Once parent integrates foundation you will run actual TDD/checks in a follow-up. Use Flutter 3.50.3 /Users/rafsun/fvm/versions/3.50.3/bin. Write focused fake-repository tests under test/state and docs/tdd-state.md. Keep files ownership disjoint. Final report files, behavior decisions, actual tests versus blocked, any contract issue.
```

## 03-ui.txt

```plaintext
You are the UI/app implementer for Notice 101. Read AGENTS.md, docs/specification.md and contracts/notices.md first. Own ONLY UI/app files in contract, no pubspec/domain/data/controller changes, no commits/push/merge, no nested agents. Build polished cyan/ink Android inbox from inspected Mobbin patterns explicitly documented in specification: Deel hierarchy, IKEA inline accordion, Garmin empty, PayPal clear retry; do not copy iOS chrome or add extra screens/tabs. Full English/Bangla easy_localization, bundled official NotoSansBengali font+license (download original official source if possible), light/dark/System persisted preferences, generated-controller integration, stable interaction/state keys per contract, clear debug controls, friendly rollback snackbar Retry, 5-second skeleton, empty/error/refresh. Screens must not import data. App composition main may import bootstrap, repository override via domain provider. Do not fake state with static content. Implement widget tests and real integration_test phone journeys where possible; use contract APIs exactly. Foundation and state are in other worktrees, so initial compilation may be blocked; state that honestly and do not invent passing TDD. Build against contract and ask parent for changes through final report, not editing ownership boundaries. Use Flutter 3.50.3 /Users/rafsun/fvm/versions/3.50.3/bin, format owned Dart. Accessibility, 48dp targets, large Bangla text, safe areas, reduced motion. Document source pattern rationale in docs/design.md and actual test outputs in docs/tdd-ui.md. Final report files, tests, blockers.
```

## 04-data-resume.txt

```plaintext
Continue implementation now; prior SDK attempts were blocked by an overly narrow shell allowlist, which parent has corrected. Use the absolute SDK or inherited PATH. Bash tool is now allowed for the scoped build commands; still never commit/push/merge or change global state. Parent has observed Flutter 3.50.3 stable and Dart 3.14.3. Do not return a plan: implement, execute tests, finish your owned files.

The five supplied fixtures (preserve exact IDs, English fields, category, time, read status; normalize broken PDF Bangla typography to correct Bangla):
n_001 classes, Class rescheduled, Tomorrow's Math class moves from 4 PM to 5 PM., 09:45:00, false. Bangla title ক্লাসের সময় পরিবর্তন; body আগামীকালের গণিত ক্লাস বিকাল ৪টার বদলে ৫টায় হবে।
n_002 general, Holiday notice, Classes will be off on Monday for the national holiday., 11:59:59, true. Bangla title ছুটির বিজ্ঞপ্তি; body জাতীয় ছুটির কারণে সোমবার ক্লাস বন্ধ থাকবে।
n_003 exams, Exam reminder, Model Test 2 starts tomorrow at 10 AM. Be ready 10 minutes early., 16:00:01, false. Bangla title পরীক্ষার অনুস্মারক; body মডেল টেস্ট ২ আগামীকাল সকাল ১০টায় শুরু হবে। ১০ মিনিট আগে প্রস্তুত থাকুন।
n_004 general, App update available, Update the app to get the latest fixes and features., 17:30:00, true. Bangla title অ্যাপের নতুন সংস্করণ এসেছে; body সর্বশেষ ফিক্স ও ফিচার পেতে অ্যাপ আপডেট করুন।
n_005 classes, Live class recording available, Yesterday's English class recording is now available., 19:00:00, true. Bangla title লাইভ ক্লাসের রেকর্ডিং পাওয়া যাচ্ছে; body গতকালের ইংরেজি ক্লাসের রেকর্ডিং এখন পাওয়া যাচ্ছে।
Add seven plausible bilingual fictional notices. Use installed Android SDK 36 and JAVA_HOME=/Library/Java/JavaVirtualMachines/jdk-17.jdk/Contents/Home for local build if needed, without global config changes. Do not accept new licenses. Keep pubspec asset directories created even if UI worker will supply actual fonts/translations.
```

## 05-state-review.txt

```plaintext
Parent reviewed your controller/state source. Foundation domain/pubspec are now copied into YOUR state worktree as read-only integration context; do not edit them. Actual pub get/codegen/tests can now run. Bash allowlist corrected to permit scoped SDK/build commands. Use absolute SDK or inherited PATH. Remain state ownership only; no commits/push/nested agents. Implement these review findings with real regression tests:
1. resetFixtures currently awaits repo.reset without marking busy or superseding fetch until afterward; a tap/save or older fetch can race it. Add explicit reset-operation guard spanning reset and reload, prevent writes and competing mock controls, invalidate old fetch immediately, handle reset failure as friendly state (no uncaught Future). Expose busy state through existing isLoading/isRefreshing flags for UI, not undocumented API changes.
2. Pending read-all currently allows repeat taps on an already expanded now-optimistic card to collapse (because _pendingReadId is null); contract requires duplicate action protection, assert intentional behavior and keep mutation state correct.
3. Ensure ref disposal during fetch/save doesn't write disposed notifier state; protect if needed using current Riverpod API.
Generate .g.dart and run flutter test test/state and targeted analyze/format. Do NOT fake red evidence by erasing completed code; honestly record earlier tests-before-compile limitation. For NEW fixes, actual regression RED then GREEN is required. Deliver actual outputs, no claimed test count without command output.
```

## 06-data-review.txt

```plaintext
Parent source review findings for foundation/data. Keep original ownership; no commits/push/nested agents. Implement with failing regression tests before fixes and record RED/GREEN.
1. Mock endpoint response bodies do not match the assessment contract: GET /notices must include server_time plus notices; POST /notices/{id}/read must return id and is_read true; POST /notices/read-all must return updated count (count only flags changed by this save). Current {'ok':true} is insufficient even though repository ignores body. Add adapter-level Dio response tests and fix. Inject clock if needed; server_time is actual mock API time, never fabricated dates on notices.
2. Remove material_ui and cupertino_icons if unused; inspect current Flutter 3.50 material separation before removal (do not guess). Ensure app label Notice 101, not notice_101. Platform compile/target must work with installed SDK36 and Java17; no global SDK/Java settings, no accepting licenses.
3. Parent's UI worker will require assets/fonts/NotoSansBengali-Variable.ttf to be declared as a font or loaded via FontLoader; they use FontLoader so pubspec assets directory sufficient. Check .gitignore excludes local artifacts, .font-dl if copied accidentally, and includes generated .g.dart/.freezed.dart.
4. Recheck storage failures and resets preserve prior flags and no secrets/real network.
Run your focused tests, analyze owned code and formatter; report exact counts. Do not call app unit tests live backend validation.
```

## 07-ui-integration-review.txt

```plaintext
Parent integrated source and actually ran pub get, codegen, flutter analyze, flutter test. 108 tests pass but analyze FAILS with 21 issues, and one test is a false-positive tap warning. Fix in your UI worktree; foundation/domain/data/state now copied there as read-only integration context. Remain your original UI ownership only, no commits/push/nested agents.

1. Flutter 3.50.3 has deprecated flutter/material.dart in favor of package:material_ui/material_ui.dart. material_ui dependency already exists in foundation. Migrate your imports and remove unnecessary imports; do not suppress lints. Read actual installed API if needed. Run codegen, format, flutter analyze and widget tests.
2. test/widgets/localization_theme_a11y_test.dart 'large Bangla text (2x)' taps offscreen notice-n_001 at y819 outside 360x780 and still passes. Scroll ensureVisible, make missed tap fatal, assert expanded body actually appears and text does not overflow. Fix test honestly before claiming 2x interaction coverage.
3. Format provided HH:mm:ss publishedAt times to localized time without inventing dates; currently you format only ISO and leave provided times unchanged. Add test for supplied 09:45:00 English/Bangla digits.
4. Unknown category labels may stay English; real categories can be read from /Volumes/works/projects/notice-101-data/assets/data/notices.json. Localize all actual fixture categories.
5. UI should visibly disable debug mutations, mark-all and card writes during reset busy exposed through isRefreshing, rather than looking active while controller rejects. Do not disable harmless filter/preferences.
6. Read your phone integration journey for offscreen card interaction (first expansion can push second below viewport) and add ensureVisible before taps. No ADB from worker. Parent will execute phone journey.
Add a minimal GitHub Actions workflow under .github/workflows/flutter.yml (new ownership granted): pin Flutter 3.50.3 stable, pub get, codegen (current build_runner removed --delete-conflicting-outputs so use just build), format check, analyze, tests; no deployment/publishing.
Record actual outputs in docs/tdd-ui.md, noting initial UI test-first limitation. Do not fabricate failed-first tests. New behavior fixes require genuine regression RED/GREEN.
```

## 08-independent-review.txt

```plaintext
Independent read-only review. Review /Volumes/works/projects/notice-101 implementation against its docs/specification.md and contracts/notices.md. Your cwd is the state worktree; read the integrated repository via absolute paths. DO NOT edit files, commit, push, run ADB, spawn agents or change settings. Focus on correctness of optimistic read/read-all rollback, retry intent, stale refresh races, persistence failure ordering, pinning in Unread, localization and UI error/empty states. Cite exact file/line and concrete reproduction for findings, severity and suggested minimal fix. UI worker is already fixing: material import deprecation, provided HH:mm:ss localization, actual fixture category localization, 2x text test offscreen tap, reset visual busy affordances, and integration-test ensureVisible. Data follow-up already identified missing endpoint response fields server_time/id/is_read/updated. Do not duplicate these known findings unless you find an additional concrete bug. Distinguish real bugs from style preferences. No passing test claims unless observed. Return concise findings or explicit no additional findings, with coverage limits.
```

## 09-retry-race-fix.txt

```plaintext
Independent review found a concrete retry race; fix under State ownership only. Read current root docs/specification.md and your controller. No commits/push/merge, no nested agents.
Repro: fail save on A -> Retry snackbar; open unread B starts save; tap Retry before B's 650ms save completes. retrySave currently returns because isSaving, snackbar action dismisses, and A's failed intent stays stranded with hasSaveRetry true and no visible action.
Implement genuine regression test RED then minimal GREEN. Preferred controller mechanism: a user Retry while another save is pending must not silently drop; queue/defer the specific failed intent until current save settles, deduplicate rapid Retry taps, and avoid reapplying a satisfied intent after mark-all. Preserve unrelated failed intent/error when deferred retry succeeds and do not write after disposal. If you choose an alternative robust mechanism, explain why. Do not change public contract signatures. Add tests for pending B success, B failure, mark-all satisfying A, duplicate Retry taps, disposal and existing serialized write behavior. Ensure failed-intent queue is cleared by reset/explicit error dismissal as appropriate; no deadlocks from awaiting self. You may edit only state files/test/state/docs/tdd-state.md. Run all your state tests and analyze/format. Parent independently reruns integrated checks.
```

## 10-phone-review-delivery-tool.txt

```plaintext
Parent phone integration test FAILED on real device. Fix under UI/test ownership, no commits/push/nested agents.
Exact failure: flutter test integration_test/notice_board_journey_test.dart -d c4ce0fdf built/installed then failed at openDebugSheetAndTap line91 (reset scenario) with GoRouter assertion 'You have popped the last page off of the stack, there are no pages left to show'. Reset tile auto-pops sheet; after 200ms the outgoing sheet still exists in tree, helper Navigator.pop pops the root page. Fix helper using actual route lifecycle (only pop if sheet route is still current/active) and await dismissal properly. Add a regression widget test exercising helper-equivalent reset modal dismissal so double-pop cannot recur; real RED then GREEN. Parent will rerun full phone test. Examine language switch branch for similarly stale context during locale rebuild.
Also improve header on first-load error: it currently says 'Getting the latest notices' indefinitely alongside 'You are offline'. Show a localized error-aware subtitle (or neutral subtitle) rather than claiming ongoing fetch after failure. Preserve original empty/loading UI.

Additional tooling ownership granted: scripts/publish_github.py, a stdlib-only CLI delivery helper. Implement a SAFE dry-run by default, explicit --publish flag, optional --ref local commit default HEAD and --message. It must use composio proxy with exact account github_refind-kalong (no tokens read/extracted), verify authenticated GitHub login mofakkharul-29 and repository private before writes. All subprocess GET calls stdin=DEVNULL (inherited open stdin causes hangs). JSON writes via -d -/input=json.dumps. Capture JSON, print ONLY selected safe fields, never raw repository responses (may contain temporary clone credentials). For committed local git tree, create remote Git tree for exact files/modes; UTF8 file content can inline, binary files need POST /git/blobs base64 first. Reuse unchanged remote tree blobs by path+sha to minimize uploads. Never upload untracked files/secrets/.git/build; consume git ls-tree only. Enforce root repo remote owner/name. Refuse symlinks unless explicitly handled safe. Read current remote main, create remote commit with explicit author and committer Mofakkharul Islam/mofakkharulislam29.info@gmail.com; advance refs/heads/main with force false. No force push/deletion/public release. Local commits stay signed by existing config; do not attach invalid signatures to remote commits with different parents; document API commits don't assert GitHub Verified. Read back exact branch SHA and tree; exit nonzero on mismatch. Never use gh default auth (rjarman) or change global credentials. A failed readback must not blindly repeat write. This script exists because only Composio has intended GitHub credentials; normal git/gh belongs to another account. Do not run --publish yourself. Parent will inspect and execute. Tests for payload building or dry-run if useful; no side effect tests. Include clean error handling/timeouts and retry GET only.
Update docs/tdd-ui.md with actual failure/fix and tool usage. Format/analyze/widget tests must remain clean. Parent owns README/evidence docs.
```

## 11-material-dependency-correction.txt

```plaintext
Correction from integrated source evidence: material_ui is NOT unused. UI review has migrated every Material import to package:material_ui/material_ui.dart because Flutter3.50 deprecates flutter/material.dart. Parent full analyzer passes and 117 tests pass with material_ui. You inspected only data worktree and incorrectly removed a cross-owner dependency. Restore material_ui at latest compatible published version (original was ^1.1.0 resolved1.13.0); retain cupertino_icons removal. Update foundation_config_test to assert material_ui IS present (used by UI), cupertino_icons absent, not false assumption all template packages unused. Remove stale Cupertino comment. Run pub get, focused tests/analyze/format; do not edit any UI source. No commits/push/nested agents. Document correction in tdd-data.md. This is a dependency-integration fix, not new runtime behavior requiring manufactured RED; test current absent dependency genuinely first. Rest of your API changes reviewed and accepted pending parent rerun.
```

## 12-phone-snackbar-readiness.txt

```plaintext
Parent reran physical integration on c4ce0fdf after modal fix. It now passes reset and reading, then FAILS at line166: expected find.byKey(retrySave).hitTestable findsOneWidget, found0. pumpUntilFound finds the newly mounted snackbar before its entrance animation makes the action hit-testable. Fix synchronization without weakening assertions: wait for hitTestable finder before tapping Retry (and inspect remaining taps for same mounted-versus-ready race). Keep actual body/count assertions. Add a focused widget regression for waiting through Snackbar entrance to demonstrate readiness. No ADB, no commits/push. Run host widget suite, analyze, format. Do not add more product scope or change working data/state. Parent will rerun phone again. Prefer quick minimal fix; keep existing delivery helper unchanged unless tests expose a problem.
```
