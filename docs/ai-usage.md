# AI usage and prompt log

This project uses AI-assisted implementation with human-requested scope, three isolated Claude Code CLI workers, and a separate parent review/verification. This log records implementation prompts verbatim, not fabricated model conversations. User specification and decisions are in specification.md. Mobbin research queries: “Notification inbox with read and unread items”, “Notification inbox empty state”, “Error state with retry button”, “Expandable cards showing full text”. References and actual adopted patterns are in specification.md. Tool validation and actual evidence will be recorded separately.

## User build authorization

“Ok let’s build use sub agents to make it faster and you can review later”

Additional instruction: “If possible use latest flutter”. Installed and observed Flutter 3.50.3 stable / Dart 3.14.3 using project-specific SDK, without altering global SDK.

## Implementation prompts

The following files contain the exact dispatched prompts, in dispatch order:
1. prompts/01-data.txt
2. prompts/02-state.txt
3. prompts/03-ui.txt

4. prompts/04-data-resume.txt — corrected shell permissions and supplied PDF fixture text.
5. prompts/05-state-review.txt — reset/disposal/duplicate-tap review fixes.
6. prompts/06-data-review.txt — mock response shape and scaffold review.
7. prompts/07-ui-integration-review.txt — actual analyzer findings, time/category localization, large-text false-positive test and CI.
8. prompts/08-independent-review.txt — separate read-only correctness review.
9. prompts/09-retry-race-fix.txt — independent review's Retry-during-save race.
10. prompts/10-phone-review-delivery-tool.txt — actual physical-device integration failure and safe Composio delivery tooling.

11. prompts/11-material-dependency-correction.txt — restore Material dependency used by another workstream.
12. prompts/12-phone-snackbar-readiness.txt — real-phone snackbar entrance synchronization failure and regression fix.

The consolidated [single-file prompt log](ai-prompts.md) contains the numbered payloads verbatim. A final documentation-only Opus pass concatenated those files; the parent read back the twelve numbered sections. It did not implement application behavior or claim test results.

Follow-up dispatches instruct the worker to read the corresponding numbered file and execute it, preserving its original ownership plus any explicit grant. One resume attempt used an invalid session ID and exited before doing work; it was corrected with the existing worktree session. Initial narrow command permissions blocked SDK calls; those runs are not validation. Do not confuse successful CLI exit with completed implementation.

Workers also receive repository AGENTS.md, contracts/notices.md and docs/specification.md. Model opus resolved by live preflight to claude-opus-5-5, Anthropic firstParty/Max. Effort medium (independent read-only review low). No worker may commit or push. Parent review and follow-up prompts are listed above as dispatched.

## TDD limitations

The initial state/UI worktrees had no runnable foundation; their first implementations and tests were written together. They are regression coverage, not observed failing-first TDD. The initial plan did not adequately sequence executable foundation before those workers. Follow-up fixes use actual regression RED/GREEN evidence. See docs/tdd-state.md and docs/tdd-ui.md; no retroactive RED is manufactured by deleting working code.
