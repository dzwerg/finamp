# Finamp E-Ink – implementation roadmap

Target: a comfortable, reliable Jellyfin offline player for color e-paper Android phones, initially Bigme OS 5.0 / Android 14. This is an opt-in extension of Finamp, not a rewrite. Follow AGENTS.md.

## Baseline and handoff (before implementation)
- [x] Verify a clean working tree and the actual branch/commit. Inspect existing settings, themes, player widgets, download service, native Android code, tests and CI before touching code.
- [x] Determine the supported Flutter SDK from repository tooling/CI; record exact versions and baseline analysis/test results. This branch currently reports version 1.1.0+204 and Dart ^3.9.0; the user's installed original was 1.0.2.
- [x] Verify that the filesystem classification fix (commit a7da2dffe2fda8e8ee446bc31d57d209ea585719) is present.
- [x] Keep track of progress in this file, including commands/results, commit references and any blockers. Mark an item complete only with evidence.

## WP1 – persistent E-Ink settings and theme
- [x] Add "E-Ink mode" (default off) in the existing appearance/layout settings, using the existing persisted settings architecture and localization.
- [x] Implement a centralized E-Ink display policy readable by relevant widgets. Keep each preference persistent and effective without restarting the app where practical.
- [x] When enabled, use a contrast-rich light palette (opaque white surfaces, black/near-black text, discernible borders and focus/selection states). Color accents and original color album art remain enabled by default; optional monochrome UI and hide-cover settings must not be forced.
- [x] Disable decorative gradients, shadows, transparency and album-derived/dynamic backgrounds only in E-Ink mode. Keep icons, text scaling, accessibility and navigation intact.
- [x] Acceptance: settings survive relaunch; switching off immediately restores the user's previous normal theme/options; widget tests cover defaults, toggling, persistence and color artwork policy.

## WP2 – reduce unnecessary rendering and animations
- [x] Audit transitions, Hero animations, fades, shimmer/animated skeletons, spinners, marquee, visualizers and repeating UI timers. Use a central reduced-motion policy; honor system accessibility preferences too.
- [x] Replace infinite animations with static status indicators and clear text; use immediate navigation/transitions where compatible. Replace marquee by ellipsis or accessible static wrapping.
- [x] Keep scroll/gesture interactions responsive; no forced full redraws, global frame rate caps, sleep loops or changes to audio timing. Localize rebuilds; do not make a whole screen depend on a rapidly changing playback stream.
- [x] Acceptance: no intentional repeating decorative animation when enabled; loading/error/empty states still communicate status; normal mode retains existing animation behavior. Test transitions and persistent loading state (avoid pumpAndSettle on intentional normal-mode infinite animations).

## WP3 – player and library optimization
- [x] Apply E-Ink policy to mini player, full player, queue, album/artist/track lists, search, download UI and relevant dialogs. Avoid redesigning unrelated navigation.
- [x] Keep transport controls, queue, current song, shuffle/repeat, download/online status and manual seek immediately responsive. Keep color covers by default; optionally hide art in lists and player with meaningful text layout.
- [x] Offer display-only progress refresh choices 1 s, 5 s (E-Ink default), 10 s, 30 s and static (refresh on explicit interaction/state/track change). Actual audio clock and position, accurate seek, notification/media session and lock screen behavior must not be throttled. Seek, pause, skip, resume and track changes refresh immediately. Cancel subscriptions/timers when no longer needed.
- [x] Coalesce visible download progress updates; completion, errors and user interactions must remain immediate. Keep full background download functionality.
- [x] Acceptance: automated tests verify bounded presentation updates using controlled time, immediate refresh on state/seek/track events and no throttling when off. Check readable text, large targets and long titles.

## WP4 – reliable offline downloads and removable SD storage
- [x] Preserve the existing ENOSPC fix and add regression coverage: actual out-of-space errors separately from missing/removed volume, denied access and other I/O errors. Prefer structured error codes when supported; use conservative text matching only as fallback.
- [x] Validate the selected storage destination through existing platform abstractions. Android removable volume may not exist immediately after cold boot. Never assume a fixed SD UUID/path; never silently create an internal fallback or label missing storage as full.
- [x] Pause affected transfers/queue safely when unavailable; report reason and offer retry/reselection. Resume only when the intended writable destination is available, with bounded retries/backoff and no busy loops. Preserve completed items, database references and queued intent; don't delete or redownload completed files unnecessarily.
- [x] Add optional low download concurrency (1/2, default 1 in an opt-in low-concurrency setting; normal mode retains existing behavior), if supported by downloader API. Add independent optional cover prefetch control without removing requested cover downloads or blocking audio.
- [x] For Android 14+, use supported storage access methods; inspect actual target SDK and downloader support for document URIs/permissions. No mandatory adb grants, root, all-files permission expansion or broad storage bypass. If unavoidable limitations remain, explain them clearly and preserve user data.
- [x] Acceptance: unit/integration tests simulate disk full, missing destination, permission failure and return of volume, including restart and bounded retry; no silent storage migration. Native DSF/DSD/5.1 support is outside scope; preserve upstream playback/transcoding behavior.

## WP5 – independent Android test APK and CI
- [x] Configure a fork-only Android installable variant with unique application ID (proposed com.datenzwerg.finamp.eink), visible name "Finamp E-Ink" and distinct deep-link scheme, while preserving the original variant and native namespace if possible. Check merged manifest, provider authorities, app links, plugin assumptions, background services, Android Auto and data dirs.
- [x] Do not migrate original app data, settings or downloads automatically; document separate login and explicitly separate download destination.
- [x] Add dedicated GitHub Actions workflow for eink / feature PRs and workflow_dispatch as appropriate; use repository-pinned compatible Flutter/JDK/Android versions and current upstream generation steps. Run format checks on changed Dart files, analyzer and relevant tests; build installable ARM64 APK (universal optional). Use a test/debug signing path without upstream signing secrets; document whether test upgrades require consistent signing, never commit private keys. No production publication.
- [x] Upload named APK, build SHA and checksum as CI artifacts. Verify actual APK identity and package installation side by side with stock Finamp when hardware/emulator is available.
- [x] Document build/install commands, test results and limitations. CI must actually execute; do not label an unrun workflow green.

## WP6 – regression and hardware acceptance
- [x] Run analysis, the complete Flutter suite and Android build on the final app sources. See the run and baseline below.
- [ ] Verify mode-off parity on hardware with a test server: settings, navigation/search, queue, favorites, playback, streaming, downloading, offline use, media controls, background playback and compatible server transcoding.
- [ ] On Bigme OS 5.0, compare stock and E-Ink mode: scrolling, page transitions, color covers, readability, ghosting, static progress while paused, playback with screen off. No fabricated performance numbers; record actual observed device behavior.
- [ ] Verify cold boot with SD inserted, temporarily absent and later available; safely eject only when idle, then reinsert. Confirm one track, a multi-GB album and a larger library download to selected SD directory, not internal storage. Confirm supported audio formats play in airplane mode, queue survives restart, and existing originals remain intact.
- [x] Provide a test APK and the pending hardware checklist below. Hardware testing belongs to Markus; when hardware is unavailable, ship a test APK and checklist and mark hardware acceptance PENDING. Do not equate emulator or unit tests with Bigme validation.

## Out of scope
- New playback engines/codecs, native DSD/5.1, Jellyfin server changes, a redesigned player, unrelated refactors/feature requests, vendor-private E-Ink SDK and hardware waveform control (separate verified project only).
- No upstream branch changes, forced pushes, automatic release publication, or destructive storage operations.

## Status

Bigme OS 5.0 / Android 14 hardware acceptance is pending. All tests below use local fixtures unless explicitly stated.

### Baseline · `8a0fd8b`

Clean `eink`, no diff from `a7da2df` in the download service. Reviewed Flutter and Android code, tests, CONTRIBUTING and CI. Finamp 1.1.0+204, Flutter 3.47.9 (c197ca5199), Dart 3.13.7, Gradle 8.14.4, Android compile/target 36. Local Java 21, CI JDK 17. No local Android SDK or device.

- `flutter pub get --enforce-lockfile` succeeded. `flutter analyze --no-pub` returned 11 warnings, 8 infos and no errors. Subsequent comparisons include message, file, diagnostic code and multiplicity, excluding line and column.
- `flutter test --no-pub -r expanded` initially blocked by missing native GTK/X11/Xi headers and Clang. After setting up a local Debian sysroot and Clang 19, 115 passed and 25 failed in `player_output_access_test.dart` (8 px overflow in the player toolbar at player_screen.dart:304). Track this in WP3.

### WP1 · persistent color display policy

Hive field 167 defaults off. The layout switch selects a fixed light theme without changing the saved theme, accent or cover settings. Album backgrounds, masks, player shadows and dynamic palettes are bypassed. Color artwork remains enabled. No optional monochrome or hide-art mode added.

- `flutter gen-l10n`, `dart run build_runner build --delete-conflicting-outputs`, `dart format` on edited sources and `git diff --check` succeeded. Existing generator warnings concern the pinned analyzer language level and json_annotation constraint.
- `flutter analyze --no-pub` returned the same 19 baseline diagnostics. `flutter test --no-pub -r expanded test/eink_settings_test.dart test/item_card_semantics_test.dart test/music_screen_header_semantics_test.dart` passed 4/4. The first widget fixture blocked on file I/O with the fake clock and was stopped. The passing suite isolates the widget clock from a separate disk-backed Hive reopen test.
- Device restart, readability and Android system bars remain hardware checks.

### WP2 · reduced motion (WP1 commit `e7d84a0`)

Static localized loading labels or compact semantic icons, pull-to-refresh, no decorative loops, static track markers, line-level synced lyrics, still titles, Hero suppression and instant navigation/menu transitions. The index scrolling library requires positive duration, so use 1 ms. The download overview now owns and disposes one count timer. Sleep timer, background service clocks and snackbar startup checks remain functional. Flutter controls can still have short interaction feedback.

- `dart format` on edited sources and `git diff --check` passed. `flutter analyze --no-pub` returned the 19 baseline diagnostics only.
- `flutter test --no-pub -r expanded test/eink_motion_test.dart test/server_discovery_status_test.dart test/artist_download_count_test.dart test/track_letter_navigation_test.dart test/eink_settings_test.dart` passed 32/32. Includes 30 seconds of simulated loading, system reduced motion, zero-duration transitions and normal-mode spinner/marquee.
- Next WP3, including the existing toolbar overflow. Local tools are under /workspace/work (flutter/bin, bin, pub, home and sysroot). Run with PATH prefixed by both bin directories, PUB_CACHE and HOME pointing at those local directories.

### WP3 · presentation intervals (WP2 commit `43f6d19`)

Hive 168 stores 1/5/10/30 seconds or 0 (static). Only display consumers change clocks. Seeks use the read-only player discontinuity stream. Playback state and item changes reset the display immediately. Existing search, lists, menus and artwork use the shared theme and motion rules. Coalesced active downloads and counts retain immediate terminal changes. Fixed the baseline toolbar overflow by allowing the full 48 logical pixels per action.

- `flutter gen-l10n`, `dart run build_runner build --delete-conflicting-outputs`, `dart format` and `git diff --check` succeeded. `flutter analyze --no-pub` returned the same 19 baseline diagnostics.
- The initial stream switch delayed pause updates. Replaced it with a persistent jump subscription and a cancellable display timer. Stopped stalled fixture runs and moved subscription cancellation outside simulated time. Final `flutter test --no-pub -r expanded test/eink_progress_test.dart test/progress_slider_seek_test.dart test/player_output_access_test.dart test/item_card_semantics_test.dart test/eink_settings_test.dart` passed 40/40 including all 25 earlier failures.
- Next WP4. Lock screen, background playback and physical seek response remain device checks.

### WP4 · removable storage (WP3 commit `1109ed7`)

Preserved all three disk-full messages from a7da2df. Structured errno takes precedence. Per-destination pauses keep Isar queue entries and completed references. Missing roots get 2/8/30 s probes, then explicit retry in Downloads. Reselecting a location applies to new requests only. Hive 169–171 opt into one/two transfers and independently control adjacent cover prefetch. Normal concurrency and requested cover downloads are unchanged.

- Android target 36. Use the existing path_provider app directory on the selected volume, validate OS membership and write access. background_downloader 9.5.9 supports URI tasks, but Finamp uses File paths for playback, verification and repair. Custom folders need an accessible filesystem path. A document URI alone is insufficient. No permission expansion. Downloader temporary data can still use internal cache.
- `flutter gen-l10n`, `dart run build_runner build --delete-conflicting-outputs`, `dart format` and `git diff --check` passed. Fixed invalid const calls and Flutter asynchronous assertion conflicts in the new fixtures. Final `flutter analyze --no-pub` returned the same 19 baseline diagnostics.
- `flutter test --no-pub -r expanded test/download_storage_test.dart test/eink_settings_test.dart test/offline_playlist_test.dart test/offline_artist_tracks_test.dart test/offline_shuffle_count_test.dart test/artist_download_count_test.dart test/eink_progress_test.dart` passed 29/29. Temporary filesystem, simulated mounts, restart of the storage guard, fake time and Hive. Native background task cancellation, real Isar queues across Android restarts and physical SD changes still require device verification.
- Next WP5, isolated test APK on eink.

### WP5 · Android test build (WP4 commit `ad7d601`)

Isolated opt-in application ID `com.datenzwerg.finamp.eink`, label Finamp E-Ink, scheme `finamp-eink://`. Native namespace and in-process channels remain unchanged. The provider authority uses applicationId, Dart art URIs use packageInfo.packageName, and Android music-player intents use the selected scheme. Standard builds leave the property unset. No data migration. Sign in separately and choose a new app-specific SD folder, never stock Finamp's folder.

- `actionlint .github/workflows/eink.yml`, shell syntax checks, source-manifest fixtures (positive, wrong scheme/identity/provider), diagnostic comparator tests and `git diff --check` passed. `dart format --output=none --set-exit-if-changed` passed for 70 edited non-generated Dart files. `python3 tools/eink/analyze.py` printed all 19 existing issues and found no additions. These are local preflight results. See the CI results below for the pushed commit.
- After the baseline dependency and generation commands, run `ORG_GRADLE_PROJECT_finampEink=true flutter build apk --debug --no-pub --split-per-abi --target-platform android-arm64` then `bash tools/eink/verify-apk.sh build/app/outputs/flutter-apk/app-arm64-v8a-debug.apk` with ANDROID_HOME set. The workflow also runs the full Flutter suite. A push to eink triggers the build. GitHub only offers manual dispatch for workflows present on the default branch.
- Download the Actions artifact, extract and run `sha256sum -c SHA256SUMS`. Check commit.txt and open Finamp-E-Ink-arm64.apk on Android 14. Use the Android installation prompt for this file. Keep stock Finamp installed. The first two artifacts used different runner-local debug keys. See the signing transition below. Do not remove apps or data to resolve a signature conflict.

### WP5 verification and WP6 regression · `5cdf8ec` · 2026-12-22

- [GitHub Actions run 51109455049](https://github.com/dzwerg/finamp/actions/runs/51109455049) passed on `eink` (Flutter 3.47.9, JDK 17). Locked dependency resolution, generation and generated-file checks passed. Format check covered 70 files with zero changes. `python3 tools/eink/analyze.py` reported the same 19 baseline diagnostics (11 warnings, 8 infos), no additions. `flutter test --no-pub -r expanded` passed 158/158.
- [ARM64 test artifact for 5cdf8ec](https://github.com/dzwerg/finamp/actions/runs/51109455049/artifacts/17571380801) contains the APK, commit.txt and SHA256SUMS. APK SHA-256 for **that run only** is `bc1d35a850e1061415920d4f2b2fc1d28f7d9b9aea467db787380025ef52223b`. For subsequent runs use the checksum in the matching [eink workflow run](https://github.com/dzwerg/finamp/actions/workflows/eink.yml?query=branch%3Aeink) and its artifact.
- Verified v2 signature, arm64-v8a only, Finamp E-Ink 1.1.0 (2204), target SDK 36. Merged APK manifest checks passed for package, launcher, scheme, providers, audio service, media receiver, media browsing and car metadata. Side-by-side installation and Android Auto availability on a sideloaded build remain unverified.

### WP6 · Bigme OS 5.0 / Android 14 · PENDING (Markus)

Record the build SHA and pass/fail observations for each check. Use test media and keep the original app and its files intact.

- [ ] Install alongside stock Finamp. Confirm both launch separately, have independent settings and storage, and route their own links. Sign in separately. Confirm E-Ink defaults off.
- [ ] With E-Ink off, check the feature list in WP6 above, including search, favorites, queue persistence, direct play, transcoding, offline use, notification controls and screen-off playback.
- [ ] Toggle E-Ink, restart, compare covers, contrast, long titles, scrolling, transitions and ghosting. Check immediate seek/skip, static paused progress and screen-off audio. Switch off and verify previous appearance.
- [ ] Choose a dedicated app folder on SD. Run the cold-boot, idle removal, return, download-size and airplane-mode checks above. Verify no internal fallback, false disk-full report, lost queue or changes to stock downloads.

### Bigme follow-up · artist pagination and German downloads

- Device reports on the initial test builds: blank artist page with an intrinsic sizing error in E-Ink mode and a German download action overflowing in both modes. The first-page loading label now supports intrinsic measurement. The download header wraps its action below the title when necessary. No changes to storage or package identity.
- Regression command: `flutter test --no-pub -r expanded test/bigme_layout_test.dart`. The [eink workflow](https://github.com/dzwerg/finamp/actions/workflows/eink.yml?query=branch%3Aeink) runs it as part of the full suite. Check German list/grid loading and the transition to data at 320 dp, and the download action at 320/360 dp with normal/enlarged text in both modes. Bigme retest pending.
- Starting with `d06cd97`, trusted eink builds use the persistent GitHub Actions secret `EINK_SIGNING_IDENTITY` and increasing build numbers. Upload requires certificate SHA-256 `aaa006a2eb8811327755e06f450df0403a6f5cff224d36d0a885c3804f71af46`. Pull requests receive no signing identity or install artifact. Keep this secret intact. Losing it breaks update continuity.
- Android cannot update either earlier debug certificate with the new one. Do not uninstall or clear app data to resolve a mismatch. Preserve the existing installation and downloads. Test the new signing line on a separate device if needed.
