import { cpSync, existsSync, lstatSync, mkdirSync, writeFileSync } from 'node:fs';
import { createPublicPages, publicSitemap } from './public-pages.js';

// Update reading pages on an already packaged site without rebuilding or
// replacing its Flutter app. A full initial package still uses build:website.
const root = new URL('../../', import.meta.url);
const output = new URL('dist/website/', root);
for (const path of ['dist/', 'dist/website/']) {
  if (!existsSync(new URL(path, root)) || lstatSync(new URL(path, root)).isSymbolicLink()) {
    throw new Error('Build the complete website first; public output must be a real directory.');
  }
}
for (const path of ['play/index.html', 'release.json', 'about/styles.css']) {
  if (!existsSync(new URL(path, output))) throw new Error(`Incomplete website package: ${path}`);
}
const pages = createPublicPages();
for (const [path, html] of pages) {
  const directory = new URL(`.${path}`, output);
  // Refuse a symlink anywhere in the destination's path.
  let current = output;
  for (const part of path.split('/').filter(Boolean)) {
    current = new URL(`${part}/`, current);
    if (existsSync(current) && lstatSync(current).isSymbolicLink()) throw new Error(`Symlink in output: ${path}`);
    mkdirSync(current, { recursive: true });
  }
  const file = new URL('index.html', directory);
  if (existsSync(file) && lstatSync(file).isSymbolicLink()) throw new Error(`Symlink in output: ${path}`);
  writeFileSync(file, html);
}
for (const [source, target] of [['reading.css', 'reading.css'], ['privacy.html', 'privacy/index.html'], ['index.html', 'about/index.html']]) {
  const file = new URL(target, output);
  const parent = new URL('./', file);
  if (lstatSync(parent).isSymbolicLink() || (existsSync(file) && lstatSync(file).isSymbolicLink())) throw new Error(`Symlink in output: ${target}`);
  cpSync(new URL(`website/${source}`, root), file);
}
const sitemap = new URL('sitemap.xml', output);
if (existsSync(sitemap) && lstatSync(sitemap).isSymbolicLink()) throw new Error('Symlink in sitemap output.');
writeFileSync(sitemap, publicSitemap(pages));
console.log(`Updated ${pages.size} public pages, privacy, about, reading styles and sitemap. Existing app and release metadata retained.`);
