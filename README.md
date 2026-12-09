# ATLAS — Firefox-based Android search browser

This branch is the ATLAS Android browser workstream. It builds from Mozilla's archived
Firefox for Android (Fenix) source and applies an initial ATLAS near-black visual palette.
The existing OPEX branch is intentionally untouched.

## Source and license
- Upstream: https://github.com/mozilla-mobile/firefox-android
- Upstream is archived; Firefox Android development moved to Mozilla Central.
- Firefox Android is distributed under MPL-2.0. Preserve upstream notices and comply
  with MPL-2.0 when modifying or distributing covered source files.

## Build
Push to `atlas-firefox` or run the workflow manually from GitHub Actions.
The workflow checks out the upstream source, applies the ATLAS palette, builds
`:fenix:assembleDebug`, and uploads `ATLAS-Android-APK`.

## Current scope
This is the first build pipeline and visual foundation, not a finished recreation of the
COSMOS reference. The full home-screen composition, custom controls, animated floating
visuals, search-provider integration, and detailed browser surfaces remain follow-up work.
