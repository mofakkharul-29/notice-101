# TDD log — State child (NoticesController / NoticeBoardState)

Owner: State child. Files: `lib/features/notices/presentation/notice_board_state.dart`,
`lib/features/notices/presentation/notices_controller.dart` (+ generated `.g.dart`),
`test/state/**`, this file. SDK: `/Users/rafsun/fvm/versions/3.50.3/bin`.

## Phase 1 — tests written before compile was possible (honest limitation)

The first pass wrote the controller, the state and 31 tests against `contracts/notices.md`
before the foundation existed in this worktree: no `pubspec.yaml`, no domain files,
and `flutter test` wasn't approved in that session. **No RED was observed for these
31 tests.** The tests and implementation were written together, so they're
specification and regression coverage, not test-first evidence. I didn't
manufacture a RED after the fact by deleting working code.

First real compile and run, after the parent copied the read-only foundation (2026-12-11):

```
$ /Users/rafsun/fvm/versions/3.50.3/bin/flutter pub get        -> Got dependencies!
$ /Users/rafsun/fvm/versions/3.50.3/bin/dart run build_runner build --delete-conflicting-outputs
  ... Built with build_runner/aot in 28s; wrote 5 outputs.
$ /Users/rafsun/fvm/versions/3.50.3/bin/flutter test test/state
  00:00 +31: All tests passed!
```

Note: build_runner also rewrote the foundation's generated domain files
(`notice.freezed.dart`, `notice.g.dart`). They're untracked here, so I couldn't diff
them. I didn't hand-edit them.

## Phase 2 — parent review findings: real RED → GREEN

The regression tests were added first in `test/state/notices_controller_test.dart`
(groups `review 1/2/3`), with fake hooks `holdResets`, `failNextReset` and
`serverMarkAllRead` in `test/state/fake_notices_repository.dart`.

### RED (before any controller change)

```
$ /Users/rafsun/fvm/versions/3.50.3/bin/flutter test test/state
  review 1 ... reset is busy (isRefreshing) from start through reload [E]
    Expected: true  Actual: <false>
  review 1 ... writes and competing controls are rejected while resetting [E]
    TimeoutException after 0:00:30.000000   (second reset not rejected; it awaited the held repo.reset)
  review 1 ... older in-flight fetch is invalidated as soon as reset starts [E]
    Expected: <2>  Actual: <0>              (stale all-read snapshot applied mid-reset)
  review 1 ... reset failure becomes friendly state, not an uncaught error [E]
    NoticeFailure(storage)                  (uncaught from resetFixtures)
  review 2 ... expanded card in pending mark-all does not collapse on tap [E]
    Expected: 'n_001'  Actual: <null>
  review 3 ... disposing during load / failing load / save / reset [E] (4 tests)
    Cannot use the Ref of noticesControllerProvider after it has been disposed.
  00:30 +32 -9: Some tests failed.
```

`review 2 ... cards not affected by pending mark-all may still expand/collapse` passed
in RED too. It pins down behavior that was already intended, so it isn't part of the fix.

### Fix

- **Reset guard:** `_resetting` covers both `repository.reset()` and the reload. Reset
  bumps `_fetchGeneration` right away, so any older in-flight fetch is thrown away. It
  shows as `isRefreshing` (or `isLoading` if nothing has loaded yet). While it runs it
  rejects card taps, saves, retry, refresh, load, another reset, `setEmptyResponse`
  and `failNextLoad/Save`. If `reset()` fails, the existing content stays,
  `loadError` = the failure kind (fallback `storage`), the busy flags clear, and
  nothing throws.
- **Pending ids:** `_pendingReadId` became `_pendingIds`, the set of ids the in-flight
  save covers (one id, or every id in a mark-all). Taps on those cards are ignored;
  other read cards can still expand and collapse.
- **Disposal:** every write after an `await` is guarded with `ref.mounted`
  (Riverpod 3.5 / riverpod_annotation 4).

### GREEN

```
$ /Users/rafsun/fvm/versions/3.50.3/bin/flutter test test/state
  ... +40: review 3: disposal during async work disposing during reset is safe
  00:00 +41: All tests passed!
$ /Users/rafsun/fvm/versions/3.50.3/bin/dart format lib/features/notices/presentation/notice_board_state.dart lib/features/notices/presentation/notices_controller.dart test/state
  Formatted 4 files (3 changed)
$ /Users/rafsun/fvm/versions/3.50.3/bin/dart format --output=none --set-exit-if-changed <same paths>
  Formatted 4 files (0 changed)   exit=0
$ /Users/rafsun/fvm/versions/3.50.3/bin/flutter analyze lib/features/notices/presentation/notice_board_state.dart lib/features/notices/presentation/notices_controller.dart test/state
  No issues found!
$ /Users/rafsun/fvm/versions/3.50.3/bin/flutter test test/state   (re-run after formatting)
  +41: All tests passed!
```

## Phase 3 — independent review 08: Retry dropped while another save is pending

Repro: A's save fails and the Retry snackbar shows. The user opens unread B, so B's save
is pending. Tapping Retry before B settles made `retrySave` return (it was `isSaving`),
the snackbar closed via its action, and A's intent was left with `hasSaveRetry` true
but no visible action.

Seven regression tests were added first (group `review 4` in
`test/state/notices_controller_test.dart`).

### RED (controller unchanged; SDK invoked by absolute path)

```
$ /Users/rafsun/fvm/versions/3.50.3/bin/flutter test test/state
  review 4 ... pending B succeeds, then the deferred A retry runs [E]
    Expected: ['read:n_001', 'read:n_002', 'read:n_001']
      Actual: ['read:n_001', 'read:n_002']
  review 4 ... pending B fails; deferred A retry still runs and B error is kept retryable [E]
    Expected: 'read:n_001'  Actual: 'read:n_002'
  review 4 ... handoff leaves no window for a competing save [E]
    TimeoutException after 0:00:30.000000   (mark-all slipped in after B and awaited a held save)
  00:30 +45 -3: Some tests failed.
```

Four of the new tests also passed in RED: mark-all satisfying A, rapid duplicate Retry
taps, explicit dismissal, and disposal while queued. They guard properties of the new
mechanism and weren't failing reproductions. (Before this run, a bare `flutter` on PATH
resolved to an old Dart 3.7.2 SDK and pub resolution failed. I discarded that run.
Every command below uses the pinned absolute path.)

### Fix (`notices_controller.dart` only; public signatures unchanged)

- `retrySave()` while a different save is pending queues the failed intent in a single
  slot and returns a future that completes once the queued retry settles. Duplicate taps
  reuse that slot. If the pending save already covers the intent (same in-flight intent,
  or a read id inside a pending mark-all), the tap is a no-op.
- `_saveRead` / `_saveAll` drain the queue in `finally`, synchronously after the settled
  state is written. `isSaving` therefore goes straight back to true, with no gap for a
  competing save (one save in flight at a time). Retry never awaits itself, so it can't
  deadlock.
- A queued read intent that has since been satisfied (e.g. by mark-all) is not re-saved.
  The failure is cleared only if it is still that intent. A deferred retry that succeeds
  clears the error only when it is its own intent, so an unrelated failure from B stays
  retryable.
- `clearSaveError()` (explicit dismissal), `resetFixtures()` and disposal cancel the
  queue and complete its future without saving.
- Intents gained value equality for the coverage/identity checks.
- Known limitation, unchanged: there is one `_failedIntent` slot. If both B and A's
  deferred retry fail, the latest failure (A) is what gets offered for retry.

### GREEN

```
$ /Users/rafsun/fvm/versions/3.50.3/bin/dart run build_runner build --delete-conflicting-outputs
  Built with build_runner/aot in 7s; wrote 2 outputs.
$ /Users/rafsun/fvm/versions/3.50.3/bin/dart format lib/features/notices/presentation/notice_board_state.dart lib/features/notices/presentation/notices_controller.dart test/state
  Formatted 4 files (0 changed)
$ /Users/rafsun/fvm/versions/3.50.3/bin/dart format --output=none --set-exit-if-changed <same paths>
  Formatted 4 files (0 changed)   exit=0
$ /Users/rafsun/fvm/versions/3.50.3/bin/flutter analyze <state files + notices_controller.g.dart + test/state>
  No issues found!
$ /Users/rafsun/fvm/versions/3.50.3/bin/flutter test test/state
  00:00 +48: All tests passed!
```

I didn't run the full-repository checks or the widget and integration tests here; that
worktree belongs to the parent.

## Test inventory (FAKE repository, not the mock data layer)

- State: defaults, copyWith clearing nullables, Unread pinning.
- Load: sync build + single initial load, first-load error/retry, refresh error keeps content.
- Expand/read: optimistic read, collapse never unreads, single expanded, duplicate tap,
  competing open rejected, rollback keeps card open + token, failure kind kept, retry
  only the failed id without collapsing, token per failure, clearSaveError.
- Unread filter: pin until collapse, filter change clears pin, read-all leaves open card.
- Mark all: atomic save, duplicate rejected, rollback only previously-unread ids, retry, no-op.
- Races: refresh ignored while saving, stale refresh vs. completed and pending saves,
  expanded kept on refresh.
- Mock controls: delegation, empty response, reset, reset supersedes refresh.
- Review 1–3 regressions (10 tests, listed above).
- Review 4 (deferred retry, 7 tests): B success, B failure keeps B retryable, mark-all
  satisfies A, duplicate taps, no handoff window, dismissal cancels, disposal.
