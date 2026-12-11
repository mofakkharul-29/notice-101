# Approved specification

Owner approved implementation after chat review. Private repository mofakkharul-29/notice-101. Attribution Mofakkharul Islam <mofakkharulislam29.info@gmail.com>. Android package com.mofakkharul.notice101. Test phone c4ce0fdf (Android 14). Separate from Crewsboard.

## Product

One screen: calm bilingual student notice board; 12 fictional English/Bangla notices including supplied five. Required Flutter stable, Dart 3, flutter_riverpod + riverpod_annotation generation, go_router, dio, freezed, easy_localization. Local mock; no backend/key. Five-second fetch (explicit skeleton criterion wins over contradictory half-second appendix). Saves delayed ~650ms for demonstrable rollback. Read flags stored atomically as one local map, then mock memory updated, before success. Failed persistence is failed save.

All/Unread filters count globally unread; opening expands inline and immediately marks read. One expanded card. In Unread keep a now-read expanded card pinned until collapse or leaving filter. Collapse never marks unread. Failure restores affected flags/count and offers friendly snackbar Retry; body stays open. Retry read does not collapse. Serialize mutations/disable competing save actions; refresh must not overwrite optimistic state (serialize or disable while saving). Double taps do not duplicate saves. Mark all read one atomic save with rollback. All-read in Unread can clear list, except open card. Successful flags survive process death/restart and subsequent GET. Filters are local after all-notices fetch; API supports unread query too.

Skeletons visible for full five seconds; pull refresh; friendly no-notices and caught-up states; first-load error with Retry; refresh error keeps existing content. Offline connectivity is an input to the local simulation: fail fetch/save with friendly retry, without any real external reachability calls. Explicit debug switches fail next load/save once; empty fixture response and reset scenario. Debug controls are for demonstrable testing, clearly labeled mock controls. Network availability != proof of internet reachability. Restore device network settings after testing.

Saved language (English/Bangla), default system en/bn else en; saved System/Light/Dark via compact preferences bottom sheet. No authentication, server or extra navigation. Android target is acceptance platform. No optional swipe/undo, category filtering or attachment work ahead of core.

## Visual direction and inspected references

Use brief cyan #0891B2, pale cyan #E6F6FA, ink #0F2530, error #E5484D as starting tokens; adjust foreground contrast. Light: off-white page, clean cards, pale cyan unread treatment. Dark: deep ink page, lifted dark cards, readable cyan accents. New badge + heavier title distinguish unread independently of color. Category icon tile, localized category, time, multiline title, chevron; expanded body and small read/saving status. No emoji icon substitutes. No faded disabled-looking low-contrast read text. No decorative hero/bottom tabs.

Mobbin sources (inspected images; adapted patterns, not copied chrome):
- Deel inbox https://mobbin.com/screens/301d2fe0-80c5-456e-94f1-1315a50ec1eb — segmented All/Unread with count and title/body/time hierarchy.
- monday.com https://mobbin.com/screens/9ee5ce19-21d7-49b1-bbe2-8b7777846369 — compact filters and restrained unread tint.
- IKEA Home smart https://mobbin.com/screens/447e2143-16b2-44ed-97fc-875f87885e63 — inline accordion, heading visible, chevron conveys expansion.
- Garmin https://mobbin.com/screens/82b71ec3-e4fd-4089-a376-0458ac5f24db — restrained dark caught-up empty state.
- PayPal https://mobbin.com/screens/305815a1-eb96-4544-bde7-c1342b7e15ce — friendly error explanation plus clear retry; not payment layout.

PDF wireframes visually inspected: notice cards with category/time, New label, faded read cards; inline body; bottom rollback Retry snackbar. Skeleton list of five rows; No notices yet empty state; connection explanation and Retry error. Preserve semantics not exact wireframe styling. Support Bangla font bundled offline, full content wrapping and large text. 48dp touch, semantics for expanded/read status, reduced motion.

## Required delivery

At least three meaningful commits. README run/build commands, architecture, behavior decisions, cuts, future work, AI usage with sequential prompts file. Include contributor/executor prompts and review/fix prompts, no invented history. Tests: repository, state transitions/races/rollback/persistence, widgets localization/themes/loading/empty/error. Parent independently runs codegen, formatter then format check, flutter analyze, flutter test, Android build. Real phone install/launch/inline/read-all/rollback/retry/load-error/empty/5sec skeleton/offline-reconnect/restart; screenshots of all required states and 30-second video. Mark anything not exercised explicitly. No public release.
