# Android AdMob setup

The Android app uses `google_mobile_ads` 9.1.0 with the **legacy** Google Mobile
Ads Android SDK **25.5.0**. The app-level dependency upgrades the plugin's legacy
dependency to the requested version. Do not enable `USE_NEXT_GEN_SDK` for this
configuration. Android minimum SDK is at least 24; compile SDK is at least 35
(the installed Flutter/plugin toolchain uses Android SDK 36).
`webview_flutter_android` is pinned to 4.12.0 because 4.12.1+ migrated to built-in
Kotlin, which this project's Android template currently disables. This stays
within the Ads plugin and WebView package's supported dependency ranges.
On Windows, the root Android build packages WebView's compiled Kotlin classes
into a temporary JAR for Java compilation. This works around directory-path
access failures observed in this OneDrive workspace; it does not change the
plugin's source or add a runtime dependency. The JAR task depends on Kotlin
compilation, so it also works after a clean build.

| Setting | Value |
| --- | --- |
| Android application ID | `com.nepalquiz.nepal_quiz` |
| AdMob app ID | `ca-app-pub-5537754041902763~1056424116` |
| Live native ad unit | `ca-app-pub-5537754041902763/6379145395` |
| Development native ad unit | `ca-app-pub-3940256099942544/2247696110` |

These identifiers are public application configuration, not account credentials.
The app ID is in `mobile/android/app/src/main/AndroidManifest.xml`; ad-unit
selection and consent handling are in `mobile/lib/mobile_ads.dart`.

## Placement and audience

Separate native ads appear on Home, World, Learn and Practice. Each panel uses the configured native unit, loads only for the active page and keeps its ad when returning to the tab. The SDK supplies its native ad attribution
and AdChoices controls. There are no ad placements inside questions or answer
buttons. An unloaded or failed ad occupies no space. Containers narrower than
320 logical pixels hide the placement rather than clipping the SDK template.
Web and iOS do not initialize the Android ads SDK or request an Android ad unit. The website has a separate, configurable AdSense integration; see [website setup](WEBSITE_ADS_SETUP.md).

The publisher confirmed a **general audience, not directed at children**. Request
configuration uses the current SDK's unspecified age treatment (no assertion
that every individual user is an adult), with a maximum PG ad content rating.
Revisit this configuration if the app's intended audience changes.

## Consent

At each app launch, the app configures requests, requests fresh UMP consent
information, and shows the consent form if required. It initializes the ads SDK
once only when UMP's `canRequestAds()` permits ads. Quiz startup does not wait
for the ad network. A consent/network failure leaves ads hidden unless UMP
authorizes requests using valid prior consent.

When UMP requires a privacy entry point, **Home → More → Ad privacy choices**
opens the privacy form. Existing ads are removed while choices change, and
eligibility is checked again before loading another ad. Consent strings are
not copied into the app's own storage or reset in production.

In your AdMob account, open **Privacy & messaging**, configure and publish the
messages required for this app and its distribution regions, and supply your
privacy policy in the console. The app cannot create these account-side messages
from the SDK. An unpublished/misconfigured message can prevent ads from loading.

## Build and test

From the project root:

```powershell
# Default release preview: Google's test ad unit, never live inventory.
.\build-apk.ps1

# Explicit production ad selection (release mode only).
.\build-apk.ps1 -LiveAds

# Disable SDK initialization, consent requests and ad requests.
.\build-apk.ps1 -NoAds
```

Build output: `dist/sochaanaa.apk` and its SHA-256 file for previews.
`-LiveAds` writes `dist/sochaanaa-live-ads.apk` and its SHA-256 file separately,
so the live-inventory build is clearly distinguished from test previews. Debug/profile builds
always use the test unit, even if `ADMOB_LIVE_ADS=true` is supplied. Direct release
Flutter builds must pass `--dart-define=ADMOB_LIVE_ADS=true` to select the live unit.
`--dart-define=ADS_ENABLED=false` disables this feature on Android.

Use the default test build on a physical Android device. Check that a test ad
loads on Home, World, Learn and Practice, that quizzes still work offline, and that required
consent and privacy forms can be opened. Do not click live ads while testing.
For EEA/UK/Switzerland consent testing, use Google's documented UMP test-device
and geography settings locally; no forced geography or consent reset is bundled.

The earlier preview and final APK files used the project's debug key. Google
Play upload signing is now configured separately; see `GOOGLE_PLAY_RELEASE.md`
and use `build-aab.ps1` for the signed store bundle. New release builds use the
upload key when its private configuration is present.

## References

- [Google Mobile Ads Flutter setup](https://developers.google.com/admob/flutter/quick-start)
- [Native templates and test ad IDs](https://developers.google.com/admob/flutter/native/templates)
- [UMP consent and privacy options](https://developers.google.com/admob/flutter/privacy)
- [Flutter plugin release notes](https://pub.dev/packages/google_mobile_ads/changelog)

Automated consent, initialization and test/live selection checks are in
`mobile/test/mobile_ads_test.dart`. A real-device rendering and UMP account test
is still needed; no Android device was attached during implementation.

Verified on 25 September 2026: Flutter analysis, all nine ad tests, both Home
regression tests, release web compilation and the browser ad-isolation check
passed. The default release APK built successfully (version 0.14.1, code 22).
Inspection of the packaged manifest confirmed the supplied AdMob app ID,
minimum SDK 24 and compile/target SDK 36; its bundled SDK properties confirm
`play-services-ads` 25.5.0. This APK uses the test ad unit.

The website publishes the configured publisher’s verification record at
[app-ads.txt](https://sochaanaa.netlify.app/app-ads.txt) and a
[privacy page](https://sochaanaa.netlify.app/privacy/). Set the Netlify URL as the
developer website in the store listing and verify the result in AdMob.

Verified on 26 September 2026: the separate `sochaanaa-live-ads.apk` built
successfully for app version 0.15.0, code 23. Inspection found the configured
live native unit in all three compiled architectures and no test unit. Its
SHA-256 is recorded alongside the APK. All 14 targeted ad/Home/navigation tests
and Flutter analysis passed. No Android device was attached, so live fill and
account-side UMP messages still require a device check.

Verified on 27 September 2026: independent native placements are configured on
Home, World, Learn and Practice. All 20 targeted ad, Home, navigation and learning
tests and Flutter analysis passed. The live-ad APK rebuilt successfully; all three
architectures contain the live unit and omit the test unit, and its SHA-256 matches
the companion checksum. Actual device ad fill remains unverified.
