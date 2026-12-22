# Finamp E-Ink – implementation roadmap

Target: a comfortable, reliable Jellyfin offline player for color e-paper Android phones, initially Bigme OS 5.0 / Android 14. This is an opt-in extension of Finamp, not a rewrite. Follow AGENTS.md.

## Baseline and handoff (before implementation)
- [ ] Verify a clean working tree and the actual branch/commit. Inspect existing settings, themes, player widgets, download service, native Android code, tests and CI before touching code.
- [ ] Determine the supported Flutter SDK from repository tooling/CI; record exact versions and baseline analysis/test results. This branch currently reports version 1.1.0+204 and Dart ^3.9.0; the user's installed original was 1.0.2.
- [ ] Verify that the filesystem classification fix (commit a7da2dffe2fda8e8ee446bc31d57d209ea585719) is present.
- [ ] Keep track of progress in this file, including commands/results, commit references and any blockers. Mark an item complete only with evidence.

## WP1 – persistent E-Ink settings and theme
- [ ] Add "E-Ink mode" (default off) in the existing appearance/layout settings, using the existing persisted settings architecture and localization.
- [ ] Implement a centralized E-Ink display policy readable by relevant widgets. Keep each preference persistent and effective without restarting the app where practical.
- [ ] When enabled, use a contrast-rich light palette (opaque white surfaces, black/near-black text, discernible borders and focus/selection states). Color accents and original color album art remain enabled by default; optional monochrome UI and hide-cover settings must not be forced.
- [ ] Disable decorative gradients, shadows, transparency and album-derived/dynamic backgrounds only in E-Ink mode. Keep icons, text scaling, accessibility and navigation intact.
- [ ] Acceptance: settings survive relaunch; switching off immediately restores the user's previous normal theme/options; widget tests cover defaults, toggling, persistence and color artwork policy.

## WP2 – reduce unnecessary rendering and animations
- [ ] Audit transitions, Hero animations, fades, shimmer/animated skeletons, spinners, marquee, visualizers and repeating UI timers. Use a central reduced-motion policy; honor system accessibility preferences too.
- [ ] Replace infinite animations with static status indicators and clear text; use immediate navigation/transitions where compatible. Replace marquee by ellipsis or accessible static wrapping.
- [ ] Keep scroll/gesture interactions responsive; no forced full redraws, global frame rate caps, sleep loops or changes to audio timing. Localize rebuilds; do not make a whole screen depend on a rapidly changing playback stream.
- [ ] Acceptance: no intentional repeating decorative animation when enabled; loading/error/empty states still communicate status; normal mode retains existing animation behavior. Test transitions and persistent loading state (avoid pumpAndSettle on intentional normal-mode infinite animations).

## WP3 – player and library optimization
- [ ] Apply E-Ink policy to mini player, full player, queue, album/artist/track lists, search, download UI and relevant dialogs. Avoid redesigning unrelated navigation.
- [ ] Keep transport controls, queue, current song, shuffle/repeat, download/online status and manual seek immediately responsive. Keep color covers by default; optionally hide art in lists and player with meaningful text layout.
- [ ] Offer display-only progress refresh choices 1 s, 5 s (E-Ink default), 10 s, 30 s and static (refresh on explicit interaction/state/track change). Actual audio clock and position, accurate seek, notification/media session and lock screen behavior must not be throttled. Seek, pause, skip, resume and track changes refresh immediately. Cancel subscriptions/timers when no longer needed.
- [ ] Coalesce visible download progress updates; completion, errors and user interactions must remain immediate. Keep full background download functionality.
- [ ] Acceptance: automated tests verify bounded presentation updates using controlled time, immediate refresh on state/seek/track events and no throttling when off. Check readable text, large targets and long titles.

## WP4 – reliable offline downloads and removable SD storage
- [ ] Preserve the existing ENOSPC fix and add regression coverage: actual out-of-space errors separately from missing/removed volume, denied access and other I/O errors. Prefer structured error codes when supported; use conservative text matching only as fallback.
- [ ] Validate the selected storage destination through existing platform abstractions. Android removable volume may not exist immediately after cold boot. Never assume a fixed SD UUID/path; never silently create an internal fallback or label missing storage as full.
- [ ] Pause affected transfers/queue safely when unavailable; report reason and offer retry/reselection. Resume only when the intended writable destination is available, with bounded retries/backoff and no busy loops. Preserve completed items, database references and queued intent; don't delete or redownload completed files unnecessarily.
- [ ] Add optional low download concurrency (1/2, default 1 in an opt-in low-concurrency setting; normal mode retains existing behavior), if supported by downloader API. Add independent optional cover prefetch control without removing requested cover downloads or blocking audio.
- [ ] For Android 14+, use supported storage access methods; inspect actual target SDK and downloader support for document URIs/permissions. No mandatory adb grants, root, all-files permission expansion or broad storage bypass. If unavoidable limitations remain, explain them clearly and preserve user data.
- [ ] Acceptance: unit/integration tests simulate disk full, missing destination, permission failure and return of volume, including restart and bounded retry; no silent storage migration. Native DSF/DSD/5.1 support is outside scope; preserve upstream playback/transcoding behavior.

## WP5 – independent Android test APK and CI
- [ ] Configure a fork-only Android installable variant with unique application ID (proposed com.datenzwerg.finamp.eink), visible name "Finamp E-Ink" and distinct deep-link scheme, while preserving the original variant and native namespace if possible. Check merged manifest, provider authorities, app links, plugin assumptions, background services, Android Auto and data dirs.
- [ ] Do not migrate original app data, settings or downloads automatically; document separate login and explicitly separate download destination.
- [ ] Add dedicated GitHub Actions workflow for eink / feature PRs and workflow_dispatch as appropriate; use repository-pinned compatible Flutter/JDK/Android versions and current upstream generation steps. Run format checks on changed Dart files, analyzer and relevant tests; build installable ARM64 APK (universal optional). Use a test/debug signing path without upstream signing secrets; document whether test upgrades require consistent signing, never commit private keys. No production publication.
- [ ] Upload named APK, build SHA and checksum as CI artifacts. Verify actual APK identity and package installation side by side with stock Finamp when hardware/emulator is available.
- [ ] Document build/install commands, test results and limitations. CI must actually execute; do not label an unrun workflow green.

## WP6 – regression and hardware acceptance
- [ ] Run analysis/tests and Android build against the final commit; report pre-existing failures separately. Verify mode-off parity: settings, navigation/search, queue, favorites, playback, streaming, downloading, offline use, media controls, background playback and compatible server transcoding.
- [ ] On Bigme OS 5.0, compare stock and E-Ink mode: scrolling, page transitions, color covers, readability, ghosting, static progress while paused, playback with screen off. No fabricated performance numbers; record actual observed device behavior.
- [ ] Verify cold boot with SD inserted, temporarily absent and later available; safely eject only when idle, then reinsert. Confirm one track, a multi-GB album and a larger library download to selected SD directory, not internal storage. Confirm supported audio formats play in airplane mode, queue survives restart, and existing originals remain intact.
- [ ] Hardware testing belongs to Markus; when hardware is unavailable, ship a test APK and checklist and mark hardware acceptance PENDING. Do not equate emulator or unit tests with Bigme validation.

## Out of scope
- New playback engines/codecs, native DSD/5.1, Jellyfin server changes, a redesigned player, unrelated refactors/feature requests, vendor-private E-Ink SDK and hardware waveform control (separate verified project only).
- No upstream branch changes, forced pushes, automatic release publication, or destructive storage operations.

## Status
Existing branch: eink (derived from upstream redesign). ENOSPC classification patch already committed. No E-Ink UI implementation, CI build or hardware validation completed by this documentation change.
