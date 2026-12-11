# Notice 101 UI design notes

Scope: the single Android notice-board screen plus two bottom sheets for preferences and mock controls. There are no tabs, no hero, no extra routes, and no iOS navigation chrome. The patterns below are adapted from the Mobbin references listed in `docs/specification.md`. Only interaction and hierarchy ideas were taken; no layout or artwork was copied.

## Source patterns and how they were adapted

| Source (spec) | Pattern taken | Where in code |
|---|---|---|
| Deel inbox | Segmented All/Unread control with the global unread count. On each card: category and time on the first line, the title below in a stronger weight, then the body. | `widgets/segmented_choice.dart`, `NoticeFilterBar` in `widgets/notice_board_header.dart`, `NoticeCard` |
| monday.com | Compact filters on a tinted track. Unread cards get a restrained tint rather than a loud colour. | `SegmentedChoice` track/selected tokens, `AppTokens.cardUnread` |
| IKEA Home smart | Inline accordion. The heading stays visible, the chevron rotates to show expansion, and the body opens in place below a divider. Only one card is open at a time (controller state). | `NoticeCard` (`AnimatedSize` + `AnimatedRotation`) |
| Garmin | Restrained empty and caught-up states: an icon in a circle, a short headline, one line of explanation and one action. No illustration. | `NoticesEmptyView`, `NoticesCaughtUpView` in `widgets/notice_state_views.dart` |
| PayPal | Friendly error: says what happened in plain language and offers one prominent Retry. It never shows a raw error. (We did not use the payment layout.) | `NoticesErrorView`, `RefreshErrorBanner`, rollback snackbar in `notice_board_screen.dart` |
| PDF wireframes | Five skeleton rows, a "New" label, an inline body, a bottom rollback snackbar with Retry, and an error with a connection explanation. | `NoticeSkeletonList`, `NoticeCard`, screen snackbar |

## Visual tokens (`lib/core/theme/app_tokens.dart`)

- Brand starting points from the spec: cyan `#0891B2`, pale cyan `#E6F6FA`, ink `#0F2530`, error `#E5484D`.
- Contrast adjustments:
  - `#0891B2` on white is about 3.7:1, so text and filled buttons use cyan-700 `#0E7490` (about 5.4:1).
  - `#E5484D` is about 3.9:1 on white, so error text uses `#B4232A`. The brand red stays available as `danger`.
- Light theme: off-white page `#F5F8F9`, white cards, pale-cyan unread cards.
- Dark theme: deep ink page `#0A1A21`, lifted cards `#13262F`, cyan-400 `#22D3EE` accents and cyan-300 text accents.
- Spacing scale (`AppSpacing`), radii (`AppRadii`) and motion (`AppMotion`) are tokens. Widgets never hard-code colours.

## Unread vs read (not colour-only)

- An unread card has three cues at once: a text badge reading "New"/"নতুন", a w700 title instead of w500, and a pale-cyan tint and border.
- The badge sits at the start of the metadata line (New · category · time) rather than in a trailing column, so the title keeps the full width. At 2× Bangla text this cut the collapsed card from 789dp to 505dp.
- The screen-reader label starts with "Unread"/"অপঠিত" or "Read"/"পঠিত".
- Read cards keep full-contrast ink text. Nothing is faded or made to look disabled.
- Status inside an opened card:
  - "Saving…" with a small spinner, or a static clock icon when reduced motion is on.
  - "Marked as read" with a check icon.
  - "Not saved yet. Still unread." with an error icon, shown after a rollback.

## States

- **Initial load:** the skeleton (`state-loading`) shows for as long as the controller reports `isLoading`. The mock fetch takes 5 seconds, so the skeleton is visible for the full 5 seconds.
- **First-load error:** shows `state-error` with `retry-load`. Retry calls `load()` if nothing has loaded yet, otherwise `refresh()`.
- **Refresh error with existing content:** the list stays. An inline banner (`state-refresh-error`) offers `retry-load`.
- **No notices:** `state-empty`, with a "Check again" button as an accessible alternative to pull-to-refresh.
- **Unread filter with nothing unread:** `state-caught-up`, with "Show all notices". A card that is open but now read stays pinned through the controller's `visibleNotices`.
- **Rollback:** each new `saveErrorToken` shows a localized snackbar with `retry-save`.
  - If the snackbar is dismissed or times out without Retry, `clearSaveError()` runs, but only for that same token.
  - When a retry succeeds, the snackbar is hidden.
- **While a reload is in flight (`isRefreshing` or `isLoading`):** a mock reset is only visible this way, and the controller rejects card taps, saves and mock controls during it. So the UI disables:
  - every card tap;
  - Mark all read;
  - `fail-next-load` and `fail-next-save`;
  - `empty-response` and `reset-fixtures`.
  Filters and preferences stay enabled.
- **While a save is pending:**
  - Mark all read is disabled.
  - Pull-to-refresh is disabled through `notificationPredicate`.
  - Unread cards and the card being saved ignore taps. Read cards can still open and close.
  - Debug data switches are disabled.

## Accessibility

- Touch targets: every action is at least 48dp (theme minimum sizes, segment `minHeight`, `IconButton` defaults). A widget test checks this with `androidTapTargetGuideline` and `labeledTapTargetGuideline`.
- Card semantics: each card is one semantics node with `button`, `expanded`, `enabled`, a localized label (status, category, title, time, plus body and save status when open) and a localized `onTapHint`.
- Live regions: the header unread summary, state headlines and the refresh banner are live regions.
- Large text: nothing has a fixed text height. Segment labels and card metadata wrap, and screen content scrolls inside one `CustomScrollView`, so the header and filters scroll away at large scales. A widget test runs Bangla at 2× on a 360dp-wide phone.
- Safe areas: `SafeArea(bottom: false)` with bottom view padding added to the scroll end. Sheets use `useSafeArea` and add view padding.
- Reduced motion: `AppMotion.of(context)` returns `Duration.zero` when `MediaQuery.disableAnimations` is set. The skeleton pulse stops and spinners become static icons.

## Language and font

- easy_localization with `assets/translations/en.json` and `bn.json`. Every visible string goes through translation keys.
- Every real fixture category (`classes`, `exams`, `general`) is localized. Unknown ids fall back to the provided text.
- Imports use `package:material_ui/material_ui.dart`; `package:flutter/material.dart` is deprecated in Flutter 3.50. Because material_ui is a separate copy of Material, `NoticeApp` supplies easy_localization's translation delegate plus material_ui's `GlobalMaterialLocalizations.delegates`, not easy_localization's legacy bundle.
- Notice title and body come from `titleEn`/`titleBn` and `bodyEn`/`bodyBn` for the active locale.
- Counts use `MaterialLocalizations.formatDecimal`, so Bangla shows Bangla digits.
- Times:
  - The fixtures supply a time of day (`HH:mm:ss`). It is shown as a localized time only, for example `9:45 AM` in English and `৯:৪৫` in Bangla (Material's bn format is 24-hour `H:mm` with Bangla digits). No date is attached.
  - A full ISO-8601 timestamp is shown as medium date · time.
  - Any other value is shown exactly as provided.
  - No date is ever invented.
- Locale: easy_localization saves the choice. With no saved choice, the app follows the device locale when it is en or bn, and falls back to en otherwise.
- Font:
  - Official Noto Sans Bengali v3.011 from the `notofonts/bengali` GitHub release asset `NotoSansBengali-v3.011.zip`.
  - The zip's SHA-256 `2aca24bf…6683b1` was checked against the digest GitHub published for the release.
  - Bundled: hinted static TTFs in Regular, Medium, SemiBold and Bold, plus `OFL.txt` (SIL Open Font License 1.1).
  - Registered at startup with `FontLoader` (`lib/core/fonts.dart`), so no pubspec `fonts:` section is needed, only the `assets/fonts/` directory.
  - Used as `fontFamilyFallback`: Latin text keeps the platform font, and all Bangla glyphs use the bundled face offline.

## Appearance

- `ThemeModeController` is a generated keepAlive Riverpod notifier. It persists System/Light/Dark in `SharedPreferences` under `notice101.theme_mode`.
- `SharedPreferences` is injected through `appPreferencesProvider`, which `main.dart` overrides. Tests override it with mock values.

## Mock controls

- Opened from the flask icon (`debug-controls`). The sheet is titled "Mock controls" with a "Testing only" badge.
- It explains that only the local mock on the phone changes and that nothing is sent to a server.
- Controls: `fail-next-load`, `fail-next-save`, `empty-response` (switch) and `reset-fixtures`. Each one delegates to the generated controller.
- The "Armed" confirmation is local to the sheet. The controller does not expose armed flags.
