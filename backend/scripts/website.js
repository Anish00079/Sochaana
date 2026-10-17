import express from 'express';
import { existsSync, readFileSync } from 'node:fs';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { resolve } from 'node:path';
import { createPublicPages, publicSitemap } from './public-pages.js';

// Keep the original app preview on 5173; the public website uses 4173.
export function createWebsite() {
  const app = express();
  app.enable('strict routing');
  const website = fileURLToPath(new URL('../../website/', import.meta.url));
  const web = fileURLToPath(new URL('../../mobile/build/web/', import.meta.url));
  app.disable('x-powered-by');
  // Local preview has no Netlify inbox. Never pretend to have saved a report.
  app.post('/contact/thanks/', (req, res) => res.status(503).type('html').send('<!doctype html><html lang="en"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Report not sent</title><main><h1>Report not sent</h1><p>This local preview cannot receive reports. Use the published website to send your correction.</p><a href="https://sochaanaa.netlify.app/contact/">Open the published contact form</a></main></html>'));
  const publicPages = createPublicPages();
  for (const [path, html] of publicPages) {
    app.get([path, `${path}index.html`], (req, res) => res.type('html').send(html));
    if (path !== '/') app.get(path.slice(0, -1), (req, res) => res.redirect(301, path));
  }
  app.get('/reading.css', (req, res) => res.sendFile(`${website}/reading.css`));
  app.get('/play', (req, res) => res.redirect(301, '/play/'));
  app.get(['/play/', '/play/index.html'], (req, res) => {
    if (!existsSync(`${web}/index.html`)) {
      res.status(503).type('html').send('<!doctype html><html lang="en"><meta name="viewport" content="width=device-width, initial-scale=1"><title>SochaaNaa! — Browser app</title><main><h1>The browser app is being prepared.</h1><p>You can still try a short sample quiz.</p><a href="/about/#try-a-quiz">Try a quick quiz</a></main></html>');
      return;
    }
    res.type('html').send(readFileSync(`${web}/index.html`, 'utf8').replace(/<base href="[^"]*">/, '<base href="/play/">'));
  });
  app.get(['/privacy', '/privacy/'], (req, res) => res.sendFile(`${website}/privacy.html`));
  app.get('/app-ads.txt', (req, res) => res.sendFile(`${website}/app-ads.txt`));
  app.get('/google53b357faf493681c.html', (req, res) => res.sendFile(`${website}/google53b357faf493681c.html`));
  app.get('/sitemap.xml', (req, res) => res.type('application/xml').send(publicSitemap(publicPages)));
  for (const name of ['robots.txt']) {
    app.get(`/${name}`, (req, res) => res.sendFile(`${website}/${name}`));
  }
  for (const name of ['ads-config.js', 'web-ads.js']) {
    app.get(`/play/${name}`, (req, res) => res.sendFile(fileURLToPath(new URL(`../../mobile/web/${name}`, import.meta.url))));
  }
  app.use('/play', express.static(web));
  app.use('/about', express.static(website));
  return app;
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  const port = Number(process.env.WEBSITE_PORT || 4173);
  createWebsite().listen(port, '127.0.0.1', () => console.log(`SochaaNaa! website: http://127.0.0.1:${port}`));
}
