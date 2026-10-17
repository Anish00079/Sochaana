# Google Play release

## Scan to quiz release: 0.17.0 (build 30)

Prepared on 13 October 2026 with the existing `com.nepalquiz.nepal_quiz`
application ID and upload key.

- Browser preview: http://127.0.0.1:4173/play/ while the local preview server runs.
- Android installation preview: [sochaanaa-supabase.apk](dist/sochaanaa-supabase.apk).
- Google Play upload: [sochaanaa-play-store.aab](dist/sochaanaa-play-store.aab).
- Store release notes: [scan-to-quiz-release-notes.txt](dist/scan-to-quiz-release-notes.txt).
- Bundle checks: [scan-release-verification.json](dist/scan-release-verification.json)
  and [signature verification](dist/sochaanaa-play-store-verification.json).

The release adds the top-toolbar scanner, document/photo selection, camera
capture, local English/Devanagari recognition, reviewed quiz drafts and saved
personal quizzes. Existing sign-in, leaderboards and rooms remain enabled.
The APK uses test ads; the upload bundle uses the configured live ads.

The build targets Android 16 (API 36). Bundle verification checks the existing
upload certificate, version, non-debuggable manifest, compiled scanning features,
16 KB bundle alignment and every packaged 64-bit native library's load alignment.
Google's current requirements: [target API](https://developer.android.com/google/play/requirements/target-sdk)
and [16 KB pages](https://developer.android.com/guide/practices/page-sizes).

Upload the `.aab` in your app's Play Console release, preferably to an internal
testing track first. The `.apk` is for direct installation and is not the Play
upload file. No Android device was connected during preparation, and neither
Google Play nor the production website has been updated by this release work.
Play Console still validates account-specific requirements and the release.

Keep the private keystore and `key.properties` out of all uploads. The release
uses the same upload certificate as the previously prepared Play bundle.

## Prepared Android release: 0.16.1 (build 25)

- Installable APK: [sochaanaa-supabase.apk](dist/sochaanaa-supabase.apk).
- Play upload bundle: [sochaanaa-play-store.aab](dist/sochaanaa-play-store.aab).
- Both files have companion SHA-256 checksums and verification reports in dist/.

Built and verified on 28 September 2026. Both use package
com.nepalquiz.nepal_quiz, version 0.16.1 and version code 25. The APK uses the
same signing certificate as the previous Supabase APK. Bundletool validation,
APK/bundle signature checks, package-version checks and compiled-feature checks
passed for arm64-v8a, armeabi-v7a and x86_64. All 1,483 questions match the source.
No Android device was connected, so an on-device run has not been verified.
Neither file has been uploaded to Google Play by this update.

This release includes:

- Supabase guest accounts and daily, weekly, monthly and global leaderboards.
- Weekly resets immediately after Saturday; monthly resets after the last day
  of the month, at midnight in Nepal. Global scores remain saved.
- Custom-code 1v1 friend rooms and teacher-hosted classrooms for up to 50 students.
- Server-timed questions, correct-answer rankings, speed tie-breaks and rejoining.
- Questions advance once both 1v1 players or all classroom students answer;
  unanswered questions still time out. Each next question gets a full timer.
- Removal of Account & sync from the More menu.

The installable APK uses test ad units for local testing. The Play bundle keeps
the configured live AdMob unit; its presence was verified in every architecture.
Room screens have no ad placements. The early-advance Supabase migration and
updated website await production deployment approval. Firebase billing is not
required. See [Online rooms](ONLINE_ROOMS.md) and
[Supabase leaderboard setup](SUPABASE_LEADERBOARD.md).

Rebuild from the project root:

```powershell
.\build-apk.ps1 -SupabaseLeaderboard
.\build-aab.ps1 -SupabaseLeaderboard
```

The Supabase APK command now writes dist/sochaanaa-supabase.apk directly.
The bundle command writes dist/sochaanaa-play-store.aab. These files replace the
older previews at those paths. The generic dist/sochaanaa.apk also contains this
0.16.1 installation build; older sochaanaa-final.apk and sochaanaa-live-ads.apk
files are historical builds without these latest features.

Before publishing, test a complete quiz and account/room restoration on Android,
and update the store's Data Safety answers for online nicknames, provinces,
answers, scores, room membership and answer timing. Increment the version code
again for any later release after code 24 is uploaded.


## Upload signing

A dedicated RSA upload key was created on 27 September 2026. Gradle reads it
from the private `mobile/android/key.properties` configuration. Both private
files are excluded by `mobile/android/.gitignore`:

- `mobile/android/upload-keystore.jks`
- `mobile/android/key.properties`

Back up both files together in secure storage. Keep them private; never upload
them as store assets, publish them on the website, or commit them to source
control. Reuse this upload key for future bundles. Do not run the one-time key
creation script again or replace the key after registering it with Google Play.

Use Play App Signing for the store-distributed app. The upload key authenticates
your bundle upload; Google Play's app signing key signs the delivered APKs.
If Google Play already has an upload certificate registered for this app, compare
that certificate before uploading; an existing registration requires its original
key or Google's upload-key reset process.

Release builds now use the upload key when this configuration is present. The
previously supplied `sochaanaa-final.apk` remains signed with the old debug key.
An APK signed with a different key cannot update that installation in place.
Do not uninstall an existing app without first considering its locally saved data.

## Upload

In the release's **App bundles** section, upload `sochaanaa-play-store.aab`.
Review Google Play's validation results and complete the release details.
Preparing this file does not submit or publish a release.

For subsequent releases, increase the build number in `mobile/pubspec.yaml`
before building. Google Play version codes cannot be reused after upload.

## AdMob app-ads.txt verification

The website already serves the exact publisher record supplied by AdMob at
https://sochaanaa.netlify.app/app-ads.txt:

```text
google.com, pub-5537754041902763, DIRECT, f08c47fec0942fa0
```

Verified on 28 September 2026: the public URL returned HTTP 200 with a
`text/plain` content type and the record above. The source is
`website/app-ads.txt`; the website builder copies it to
`dist/website/app-ads.txt` for deployment.

1. In Google Play Console, open **Grow users > Store presence > Store settings**.
2. Under **Store listing contact details**, set the website to
   `https://sochaanaa.netlify.app` and save/publish the listing change as required.
   Use the website URL here, not the full app-ads.txt URL or the privacy policy URL.
3. Confirm the website link appears under **App support** on the public Play listing.
4. In AdMob, check the app's **app-ads.txt** status and request a check if offered.
   Allow at least 24 hours for crawling; updates can take a few days.

The hosted file is ready. The Play listing website setting and AdMob verification
status still need to be confirmed in those accounts. This step does not require
rebuilding or uploading another Android bundle.

Reference: [Google's app-ads.txt setup guide](https://support.google.com/admob/answer/9363762).

## Verified bundle

On 27 September 2026, version 0.15.0 (code 23) built successfully. Google's
bundletool 1.18.3 validated its structure, Java's signature verifier confirmed
the signed archive, and the certificate identifies the dedicated upload key
rather than Android Debug. The manifest package, version and AdMob app ID
match the release configuration. All three architectures contain the live
native ad unit, with no test unit or private signing files packaged. The bundle
configuration requests 16 KB page alignment. The checksum and results are in
`dist/sochaanaa-play-store.aab.sha256` and
`dist/sochaanaa-play-store-verification.json`.

No device installation, Google Play upload or publication has been performed.

Reference: https://docs.flutter.dev/deployment/android
