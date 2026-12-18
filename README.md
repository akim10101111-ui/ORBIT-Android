# WELD for Android

WELD is an Android chat client built from the open-source Stoat Android client, rebranded with the WELD identity.

## Android source

The complete upstream Android project is pinned as the `android` Git submodule at commit `04c13613d02b6c9f3cf6070b07dea6f8adef660d` from [stoatchat/for-android](https://github.com/stoatchat/for-android). The source is licensed under **GNU AGPL-3.0**; the upstream licence and attribution are retained.

Clone the project with submodules:

```bash
git clone --recurse-submodules https://github.com/akim10101111-ui/ORBIT-Android.git
cd ORBIT-Android
scripts/prepare-weld.sh
```

Open the `android` directory in Android Studio, or build it with:

```bash
cd android
./gradlew assembleDebug
```

The branding preparation step sets the application ID to `chat.weld`, updates the visible product name, and installs the WELD launcher/splash mark.

## APK builds

Every push to `main` starts the **WELD Android APK** GitHub Actions workflow. The Android SDK bootstrap uses the maintained setup action and no longer requests the retired `tools` SDK package. The installable debug APK is published as the `WELD-Android-APK` workflow artifact after the build and APK signature/package checks pass.

## Service compatibility

This client currently connects to the public Stoat-compatible service endpoints embedded in the upstream project (including `api.stoat.chat`). No independent WELD backend has been provisioned in this repository. A separate WELD server would need to implement the compatible API, file/CDN, and realtime protocols.

The upstream example Firebase configuration contains development-only placeholder credentials. A real Firebase project configured for `chat.weld` is required for reliable production push notifications.

## Licence

WELD's Android client is a rebranded derivative of [Stoat for Android](https://github.com/stoatchat/for-android), distributed under GNU AGPL-3.0. See [LICENCE](LICENCE) and the original source history for notices and attributions.
