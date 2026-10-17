# Publish the website on Netlify

## Google Search Console

The website build generates `sitemap.xml` from its public lesson routes and includes `website/robots.txt` and the
Google ownership verification file at the published site root. Keep the
verification file in future deployments. The sitemap lists the learning homepage,
lessons, source information, public app, introduction and privacy pages.

After deployment, enter `sitemap.xml` in Search Console's **Add a new sitemap**
field for `https://sochaanaa.netlify.app/`, then click **Submit**.

## Deployment

### Public-content update: 17 October 2026

Production deploy `6ad35cbfa5be709386b4d6df` publishes the expanded lessons, author/review statement, corrections form and associated privacy information. It was uploaded as a draft, checked, then published. The deployment reused the previous production file hashes for every `/play/` asset and `release.json`, retaining app **0.16.4+28**. Only public HTML, reading styles, sitemap, and equivalent `_headers`/`_redirects` rules changed. The earlier deploy `6ac5857ccac5a1efba982676` remains available for rollback.

Netlify Forms detection is now enabled (`processing_settings.ignore_html_forms: false`). The `learning-corrections` form was registered and a synthetic report was confirmed in its inbox, then deleted. Read real reports at the existing project's **Forms** page; email notifications were not configured.

Local public-page browser tests passed at 320, 390 and 1440px without JavaScript. Live HTTP checks passed for all fifteen public pages, robots, sitemap, ownership verification, the homepage redirect and unknown-lesson 404. Evidence is saved in `tmp/public-site-audit.json` and `tmp/adsense-remediation/`. Search Console's account-only inspection and sitemap submission were not available without Google authorization.

For future public-only edits, run `npm run build:public-content` and `npm run test:public-content`. This only updates the local package's public pages. Its bundled app may differ from production; do not upload that entire package without comparing releases. The 17 October deployment merged the generated public files into Netlify's current production manifest, retained all app hashes, and carried the existing Netlify routing/cache rules into `_redirects` and `_headers`.

### Previous deployment

- Website: https://sochaanaa.netlify.app
- Full browser app: https://sochaanaa.netlify.app/play/
- Netlify project: https://app.netlify.com/projects/sochaanaa
- Project ID: `ba6f2427-0eaa-4434-a8be-92ec05e070eb`

Production deploy `6ac5857ccac5a1efba982676` was published on 7 October 2026.
It serves the readable learning homepage at `/`, eight sourced lessons at
`/learn/`, source information at `/editorial/`, and the existing quiz app at
`/play/` (app 0.16.4+28). The forced homepage-to-app redirect has been removed.
Website advertising remains disabled. This deployment does not submit an
AdSense review request or change account settings.

### Earlier deployment

Production deploy `6ab7f832d4d53f888cdb1dc7` was uploaded successfully on
26 September 2026. It opens the complete app directly and contains 1,483 scored
questions and 505 reflection prompts, matching app 0.15.0+23. The packaged app
passed phone/desktop, quiz, saved progress, reading, reflection and language checks.
That deployment's production URL was public: the root returned a redirect to /play/, which
returns HTTP 200 without authentication. Netlify reports team-login protection
for non-production previews. The update did not change visibility settings.
The optional Powered by Netlify badge is disabled for this project because it
covered the app's bottom navigation on phones. No plan change is needed.
The same full-app browser checks also passed on the public production URL,
including the 320, 390 and 1440 pixel layouts and persisted quiz progress.

This is a manual static deployment. It publishes only `dist/website`, including
the full browser app at `/play/`. The current production build serves a readable learning
homepage at `/` and lessons at `/learn/`; the Play link opens the app.
The introductory page remains at `/about/`. Remove the former forced root-to-play
redirect using the updated `netlify.toml` when deploying. Netlify does not run the Express quiz backend.
Offline practice and the homepage sample quiz work without that backend.

From the workspace root:

```powershell
./build-web.ps1
npm run build:website
npx netlify-cli login
npx netlify-cli deploy --site ba6f2427-0eaa-4434-a8be-92ec05e070eb --dir dist/website --no-build --prod
```

Select the existing SochaaNaa! project when updating it. Local project linking is
saved in `.netlify/state.json`, which is ignored by Git. `netlify.toml` declares
the publish directory and disables caching of the Flutter update entry points.
No paid plan or custom domain is required by this setup.

Do not publish the workspace root. It contains private environment files and
backend data. `dist/website` contains the public assets only.

The prebuilt Flutter output is not checked into Git. Connecting the repository
to automatic Netlify builds requires a separate Flutter build pipeline; the
manual upload above works with the existing local build.

Verify the live site with the same browser checks used locally:

```powershell
$env:WEBSITE_URL = 'https://sochaanaa.netlify.app'
npm run test:website
npm run test:website-app
Remove-Item Env:WEBSITE_URL
```

For online competition, separately deploy the Express backend, rebuild the
Flutter app with its HTTPS API URL and `-OnlineEnabled`, and allow the final
Netlify origin in the backend's CORS settings. Then rebuild and redeploy the
website. Offline scores are not competitive XP.
