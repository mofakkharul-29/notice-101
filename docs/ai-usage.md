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

Workers also receive repository AGENTS.md, contracts/notices.md and docs/specification.md. Model opus resolved by live preflight to claude-opus-5-5, Anthropic firstParty/Max. Effort medium. No worker may commit or push. Parent review and follow-up prompts will be appended as they occur.
