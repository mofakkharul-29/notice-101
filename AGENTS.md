# Notice 101 delivery rules

Standalone assessment app. Source of truth: docs/specification.md and contracts/notices.md. Base branch main. Flutter 3.50.3 stable / Dart 3.14.3, pinned with FVM. Never use the old global Flutter SDK.

Use feature folders features/notices/{domain,data,presentation}. UI screens must never import data. Riverpod with riverpod_annotation generation, Freezed domain model, GoRouter, Dio mock adapter, easy_localization. Mock only; no API keys or production services.

Use TDD: write a behavior test, run and observe failure, implement, rerun; record actual RED/GREEN commands in docs/tdd-<owner>.md. Never fabricate validation. Codegen may be generated normally. Parent reviews every diff and executes integration checks.

Children must not commit, push, merge, add attribution trailers, edit other worktrees, use ADB, or change global settings. Work within assigned ownership only. No nested coding agents. Never read credentials. Preserve phone data.

All human-visible strings localized. Theme tokens for colors/spacing. Screen reader semantics, Android safe areas, 48dp targets, large text, reduced motion. No color-only unread distinction.

Commits use repository-local approved identity; signing remains enabled. Runtime evidence and mock tests are labeled honestly. No claimed live backend integration.
