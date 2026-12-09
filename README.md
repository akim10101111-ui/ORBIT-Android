# OPEX Android

Android packaging and mobile UI refinement for the upstream OPEX React mobile client.

- Upstream source: https://github.com/opexdev/mobile-app (MIT)
- The upstream client is included as the `opex` Git submodule.
- Visual refinement is applied from `patches/mobile-polish.css` during CI; upstream source remains an independently tracked submodule.
- GitHub Actions builds an installable debug APK and publishes it as the `OPEX-Android-APK` artifact.

## Build

Push to `opex-mobile-redesign` or run the **OPEX Android APK** workflow manually. CI installs the required Android platform and build tools and publishes the installable APK as the `OPEX-Android-APK` artifact.

## Important

The APK packages the OPEX client UI. Real authentication, balances, deposits, withdrawals and trading require a separately deployed and correctly configured OPEX backend. No live trading backend or credentials are included in this repository.

CI retry: AJV v8 and matching keywords are installed before web compilation.
