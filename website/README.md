# SochaaNaa! website

The website opens a readable learning homepage at `/`, with eight public lessons at `/learn/`, authorship and source information at `/editorial/`, and a corrections form at `/contact/`. These pages work without JavaScript and contain no advertising placements. `backend/scripts/public-pages.js` renders a selected set of existing lessons from `mobile/assets/learning-library.json`, preserving their text, references and original review date. `website/lesson-workshops.json` adds eight worked examples, source comparisons and sixteen explained self-check questions, dated separately from the original library. It generates the sitemap from the same routes, excluding the noindex form-success page.

The publisher is identified as Anish Nepal, the verified owner of the linked Netlify site. The new workshop writing is disclosed as AI-assisted; independent specialist review is not claimed. Do not replace that disclosure with an invented expert byline or update the original library review date merely because the website was rebuilt.

The Play link opens the complete app at /play/, built from the same mobile/lib code and mobile/assets content as Android. It includes Home, World, Learn, Practice and Progress; mixed and topic quizzes, timed practice, custom quizzes, mistake review, reading and bookmarks, timelines, illustrations, English/Nepali controls, and the unscored World reflection library.

The introductory page and sample quiz remain at /about/. Existing /play/ links and browser progress storage keep working. The first download has a loading screen and recovery links. Browser progress is local to the device and origin; it does not automatically import an Android profile.

## Build and preview

From the workspace root, run these commands in order:

1. ./build-web.ps1
2. npm run build:website
3. npm run website

Open http://127.0.0.1:4173. The app-only preview remains on port 5173 through npm run preview.

The website builder checks that all bundled assets match their mobile sources and that Dart source is no newer than the compiled app, then regenerates the public dist/website directory. It writes release.json with the app version, question and reflection counts, and content hash. Rebuild Flutter whenever app code or content changes. Do not edit generated files in dist/website.

Run npm run test:website-app to check the packaged app: root entry point, complete quiz, saved progress, five destinations, reflection search, reading, timed/custom practice, Nepali and phone/desktop sizes. Run npm run test:website to check the introduction: sample scoring, source links, error recovery, credits, FAQ and links to the full app.

## Hosting and platform features

Publish dist/website at an HTTPS domain root. Netlify serves the learning homepage directly, and redirects `/index.html` to `/`. Other static hosts can serve the same generated HTML. See [Netlify deployment](../deploy/NETLIFY.md).

Run `npm run test:public-content` after packaging to check the built site and local preview without JavaScript, complete lesson text and sources, navigation, sitemap, disabled ads and phone/desktop layouts. The full-app test enters through the homepage Play link.

For changes confined to these public pages, `npm run build:public-content` updates an existing `dist/website` package without replacing its Flutter app or release metadata. Use `npm run build:website` for a complete fresh package after compiling Flutter. The public-only command does not establish that a local app package matches production; compare release metadata before deploying the entire directory.

The corrections form uses Netlify Forms with form detection enabled, a honeypot, an optional email and no file uploads. Reports are available in the project's Forms inbox. The local Express preview deliberately returns 503 on submission because it has no inbox; it never claims to save a report. The static production form was tested end to end on 17 October 2026 and the synthetic report was removed afterward. Privacy text describes the submitted data and storage.

`npm run audit:public-site` checks the live homepage, lessons, informational pages, sitemap, robots policy, Google verification file, redirects and disabled advertising. It writes `tmp/public-site-audit.json`. Public checks do not establish Google's actual crawl or indexing status. If an OAuth token with Search Console access to the property is supplied through `SEARCH_CONSOLE_ACCESS_TOKEN`, the script also inspects the homepage and eight lesson URLs. Add `-- --submit-sitemap` to submit the sitemap after successful inspections; this requires the `webmasters` scope. Keep credentials out of source files and reports. The URL Inspection API reports Google's indexed version, not a live crawl.

The default web build matches the Android app's offline practice mode. Live rooms, guest competition and server-verified leaderboards require a separately deployed quiz backend and an online-enabled build. Run ./build-web.ps1 -ApiBaseUrl https://your-server.example -OnlineEnabled, then npm run build:website.

Allow the website origin in backend CORS settings. Supabase account redirect URLs must also include the deployed web origin before using cloud sign-in. Android AdMob native ads are Android-only; the browser does not run that SDK. New World content is English, while the existing Nepal content supports Nepali.

The introduction's photographs retain their source links and licenses. Its three-question rounds are temporary previews and do not award app XP.

## Performance checks

Startup fetches all 17 content files concurrently, preloads the app script, and opens Flutter without waiting for a service worker registration. Web tab clicks go directly to the selected page; touch swiping and native navigation remain available. Home thumbnails request decoding at their displayed pixel size.

To compare release builds, run `npm run test:website-performance -- --baseline` before rebuilding, then run `npm run test:website-performance` after packaging the new build. The baseline command keeps its original snapshot in `tmp/web-perf-baseline`; move that directory aside before starting a new comparison. Reports are written to `tmp/performance/`. Each report covers three cold and three warm visits with Chrome at 390×844, 4× CPU slowdown, 80 ms network latency and 1.5 MB/s download throughput against a local gzip server. The numbers are controlled comparisons, not promises about every device or connection.

Measured on 2026-09-26 (medians of three runs per build): final first-screen time changed from 16.44 s to 13.90 s on a cold visit (15% faster). The cold content-request span fell from 3.13 s to 0.60 s (81%). Warm-tab selection changed from 2.77 s to 2.13 s; these automated timings include browser actionability and accessibility updates, not just animation duration. Warm startup did not improve in the final run (5.61 s baseline, 6.30 s candidate), and cold-tab timing was noisy (2.85 s baseline, 4.14 s candidate). Treat these as a local three-run comparison, not a universal performance guarantee. The direct tab change removes the visible sweep through intermediate pages. All content remains included.

## Advertising

The website supports manual Google AdSense placements on Home, World, Learn and Practice, plus the introduction. The supplied publisher and display ad-unit IDs are configured. Advertising remains disabled pending Google site approval and confirmation that privacy messages are published; no advertising requests occur while disabled. See [website ad setup](../WEBSITE_ADS_SETUP.md). Android uses its separate AdMob integration. The public `/privacy/` page and `/app-ads.txt` publisher record are packaged with the site.
