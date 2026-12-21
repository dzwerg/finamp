# Finamp E-Ink – development roadmap

Target: a comfortable, reliable Jellyfin offline player for Android e-paper phones, initially Bigme OS 5.0. Preserve upstream functionality; keep E-Ink options opt-in and avoid vendor-private APIs unless verified on hardware.

## Milestone 1 – E-Ink display mode
- Add a persistent, optional E-Ink mode in Layout & Theme.
- High-contrast black/white light theme, readable text and outlines; no dynamic accent colors, gradients, or translucent backgrounds in this mode.
- Suppress animation and transition effects, animated placeholders, continuous waveform/visualization and marquee effects in E-Ink mode.
- Keep transport controls responsive; allow a static or coarsely updated progress display while maintaining precise manual seeking.
- Optional cover artwork in lists and player; provide readable text-only layouts.
- Keep default Finamp behavior unchanged while E-Ink mode is off.

## Milestone 2 – offline robustness
- Distinguish ENOSPC from missing mount, denied access, and other filesystem failures.
- Check download destination availability and avoid repeatedly starting downloads while removable storage is absent. Never create an internal fallback directory silently.
- Resume safely when the selected volume is mounted again; preserve queued and completed tracks.
- Offer low-concurrency downloads and optional cover prefetch disabled; verify with large libraries.
- Keep native DSD playback investigation separate; use server-side compatible transcoding where needed.

## Milestone 3 – Android APK
- Establish reproducible build and tests using GitHub Actions and the upstream Flutter version.
- Build a separately installable Android test APK with a distinct package ID and app name to protect the existing Finamp installation and downloaded library.
- Do not require root or device-wide permission modifications.

## Hardware acceptance tests
- Start on Bigme OS 5.0 with and without SD card; cold boot with a selected external destination.
- Download one track, a multi-GB album and a larger library; confirm actual files on SD. Confirm playback in airplane mode using supported codecs.
- Remove/reinsert SD safely while no transfer is in progress; confirm clear UI status and recovery without data loss.
- Verify controls remain readable in E-Ink refresh modes; compare page transitions, scrolling and ghosting with stock Finamp.
- Run automated tests and verify non-E-Ink mode remains unaffected.

Status: initial branch and filesystem-error classification change; E-Ink UI implementation, builds and hardware acceptance pending.
