# Website advertising

Android uses the existing AdMob native unit. The website has a separate AdSense integration: one 300 × 250 display placement on each of Home, World, Learn, and Practice, plus another near the end of `/about/`. Home places it below topic cards; World after its introduction; Learn after learning paths; Practice before chapter browsing. Ads are not inserted into questions or answer buttons. Auto ads should remain off in AdSense so anchors and full-screen ads do not cover the quiz interface.

## Current activation status

On 17 October 2026, production deploy `6ad35cbfa5be709386b4d6df` expanded all eight public lessons with worked examples, source comparisons and sixteen explained questions. It added verified site-owner attribution, an AI-assisted authorship/review disclosure, and a working private corrections form at `/contact/`. Netlify Forms detection is enabled; an actual test reached the inbox and was removed. Public access and crawl checks passed for fifteen pages. The deployed Flutter app and its release metadata were preserved byte-for-byte. Website ads remain disabled.

Search Console URL Inspection and sitemap submission were **not** performed: this session had no authorized Google connection or Search Console access token. The verification file, sitemap and public robots policy were checked, but those checks are not evidence that Google has crawled or indexed the new content. No AdSense review was submitted. Independent human specialist review of the new lesson exercises remains pending.

The site review supplied on 7 October 2026 reports **Google-served ads on screens without publisher-content** and **Low-value content**. Serving remains disabled. The local remediation replaces the root app redirect with a readable learning homepage and publishes eight existing lessons, with section references and glossary terms, at `/learn/`. These pages contain no advertising scripts or placements. Deploy and inspect the updated site before requesting another review; these code changes do not establish that Google has approved the site or resolved its content-quality assessment.

Before resubmitting, review the actual lesson text and reference accuracy, confirm that the homepage and each lesson work on the public domain without signing in or running JavaScript, and inspect the AdSense account's Auto ads setting. Keep Auto ads off and serving disabled during remediation. Review any future ad placement for substantive visible content; app menus and practice selectors should not be treated as eligible simply because they load successfully. Do not enable all configured placements as a shortcut to approval.

Run `npm run test:public-content` after building. The sitemap is generated from the same public lesson routes, including the homepage. Submit the updated sitemap in Search Console after deployment. Approval remains Google's decision; a fixed word count or number of pages does not guarantee acceptance.

The website integration is implemented but disabled pending site approval and confirmation that Google's privacy messages are published. Publisher ID `ca-pub-5537754041902763` and display ad unit `3926342061` (named `heyoo` in AdSense) are configured for Home, World, Learn, Practice, and About. The ad unit was supplied on 27 September 2026. An earlier site-status screen showed **Getting ready**, with **Authorised** ads.txt; the rejection above supersedes that status. Android AdMob IDs cannot be used as website ad-unit IDs. Disabled or incomplete configuration makes no Google advertising requests and adds no empty ad space.

For ownership verification, select **Ads.txt snippet** in AdSense. The website publishes `https://sochaanaa.netlify.app/ads.txt` with this publisher's Google seller record. Check the published-file checkbox, click **Verify**, and then **Request review** when offered. Publishing this file does not mean Google has approved the site or that ads are serving.

Configure `mobile/web/ads-config.js` after completing the account setup:

1. Add `https://sochaanaa.netlify.app` to your AdSense account and complete Google's site verification and approval process. Approval is controlled by Google.
2. Create a display ad unit. Copy its `data-ad-client` value (`ca-pub-` followed by 16 digits) and `data-ad-slot` value. Use website AdSense values, not the app's `ca-app-pub-.../...` value.
3. Set `publisherId` and the entries in `slots` (`home`, `world`, `learn`, `practice`, `about`) in the configuration. You can use separate display units for these placements. A blank slot disables that placement.
4. In AdSense **Privacy & messaging**, publish the Google consent/opt-out messages needed for the site and use `https://sochaanaa.netlify.app/privacy/` as its privacy URL. The integration uses Google's message callbacks and consent signals; it does not create a separate homemade consent decision.
5. Set `privacyMessagingConfigured: true` once those messages are configured. Keep AdSense Auto ads off and use the manual placements.
6. Set `enabled: true` only when ready to serve website ads. Run `npm run build:website` and publish `dist/website` to the existing Netlify site. Changes only to `ads-config.js` or `web-ads.js` do not require recompiling Flutter; rebuild with `./build-web.ps1` first when Dart or other web files change.

The builder creates `/ads.txt` from a supplied AdSense publisher ID, even while ads are disabled, so it can be deployed for verification first. It always publishes `/app-ads.txt` for the already configured AdMob publisher. Add the Netlify URL as the developer website in the app's store listing so AdMob can discover that file. Verify both statuses in the respective Google consoles.

## Loading and privacy behavior

The app does not wait for advertising. The browser only loads the asynchronous AdSense SDK after the first Flutter frame and when a placement enters the viewport. The ad request waits for Google's `CONSENT_DATA_READY` callback. Google then handles eligibility and the applicable consent signals. If the SDK is blocked or no ad is returned, the placement collapses and the quiz remains usable. Each placement requests at most one ad per document. Only the active, visible page requests an ad; returning to any existing tab reuses its ad. A request exposes only its own HTML slot to the SDK, preventing an inactive page from receiving another page’s ad. Progress, settings, readers and live quiz questions do not contain placements.

Google's region-specific privacy and opt-out controls appear within the placement and at `/privacy/`. **More → Privacy & ads** opens that page from both app and website. The Android UMP privacy option remains available separately when required. Disabling web ads does not disable Android ads, and changing Android's `-LiveAds` flag does not activate AdSense.

## Verification

Run `npm run test:website-ads` after packaging the website. Tests intercept the Google SDK and use synthetic IDs: no live inventory or ad clicks. They cover disabled and invalid configuration, deferred loading, consent callbacks, one request per mounted placement, unfilled/blocked ads, privacy entry points, four independent Flutter page placements, route visibility, and the About integration. Run the full website checks as well.

A live AdSense account review, consent-message check and actual ad fill cannot be verified from local mocks. Do not click your own live ads when checking the deployed site.

References: [AdSense display tags](https://support.google.com/adsense/answer/9183460), [Google Privacy & messaging API](https://developers.google.com/funding-choices/fc-api-docs), [Google consent management requirements](https://support.google.com/adsense/answer/13554116), [AdMob app-ads.txt setup](https://support.google.com/admob/answer/9363762).

Verified on 27 September 2026: mock browser tests passed for all four Flutter
destinations and About, including independent slot selection, one SDK load, no
refresh on tab return, and hidden page ads during quizzes. Full app and introduction
browser checks passed, including 320/390/1440px layouts. Serving remains disabled
pending account approval and published privacy-message confirmation.
