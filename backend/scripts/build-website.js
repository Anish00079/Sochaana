import { cpSync, existsSync, lstatSync, mkdirSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { join, resolve, relative, isAbsolute } from 'node:path';
import { createHash } from 'node:crypto';
import { createPublicPages, publicSitemap } from './public-pages.js';

const root = new URL('../../', import.meta.url);
const output = new URL('dist/website/', root);
const web = new URL('mobile/build/web/', root);
if (!existsSync(new URL('index.html', web))) throw new Error('Build the Flutter browser app first (see build-web.ps1), then run npm run build:website.');
const mobileAssets = fileURLToPath(new URL('mobile/assets/', root));
const compiledAssets = fileURLToPath(new URL('assets/assets/', web));
const assetFiles = readdirSync(mobileAssets, { recursive: true, withFileTypes: true }).filter(entry => entry.isFile());
const contentHash = createHash('sha256');
for (const entry of assetFiles.sort((a, b) => join(a.parentPath, a.name).localeCompare(join(b.parentPath, b.name)))) {
  const source = join(entry.parentPath, entry.name);
  const name = relative(mobileAssets, source);
  const compiled = join(compiledAssets, name);
  const bytes = readFileSync(source);
  if (!existsSync(compiled) || !bytes.equals(readFileSync(compiled))) {
    throw new Error(`The browser build is out of date: ${name}. Run ./build-web.ps1 first.`);
  }
  contentHash.update(name.replaceAll('\\', '/')).update(bytes);
}
const mainJsTime = statSync(new URL('main.dart.js', web)).mtimeMs;
for (const directory of ['mobile/lib/', 'flutter_client/lib/']) {
  for (const entry of readdirSync(new URL(directory, root), { recursive: true, withFileTypes: true })) {
    if (entry.isFile() && entry.name.endsWith('.dart') && statSync(join(entry.parentPath, entry.name)).mtimeMs > mainJsTime) {
      throw new Error('App source is newer than the browser build. Run ./build-web.ps1 first.');
    }
  }
}
// This directory contains generated public output only. Validate its exact
// location and reject symlinks before replacing it, so stale files cannot ship.
const distPath = resolve(fileURLToPath(new URL('dist/', root)));
const outputPath = resolve(fileURLToPath(output));
const withinDist = relative(distPath, outputPath);
mkdirSync(distPath, { recursive: true });
if (withinDist !== 'website' || isAbsolute(withinDist) || lstatSync(distPath).isSymbolicLink()) throw new Error('Unexpected website output path.');
if (existsSync(output)) {
  if (lstatSync(output).isSymbolicLink()) throw new Error('Website output must not be a symlink.');
  rmSync(output, { recursive: true });
}
mkdirSync(output, { recursive: true });
mkdirSync(new URL('about/', output));
for (const name of ['index.html', 'styles.css', 'app.js', 'assets']) {
  cpSync(new URL(`website/${name}`, root), new URL(`about/${name}`, output), { recursive: true });
}
const publicPages = createPublicPages();
for (const [path, html] of publicPages) {
  const directory = new URL(`.${path}`, output);
  mkdirSync(directory, { recursive: true });
  writeFileSync(new URL('index.html', directory), html);
}
cpSync(new URL('website/reading.css', root), new URL('reading.css', output));
mkdirSync(new URL('privacy/', output));
cpSync(new URL('website/privacy.html', root), new URL('privacy/index.html', output));
cpSync(new URL('website/app-ads.txt', root), new URL('app-ads.txt', output));
cpSync(new URL('website/google53b357faf493681c.html', root), new URL('google53b357faf493681c.html', output));
for (const name of ['robots.txt']) {
  cpSync(new URL(`website/${name}`, root), new URL(name, output));
}
writeFileSync(new URL('sitemap.xml', output), publicSitemap(publicPages));
const webAdsConfig = readFileSync(new URL('mobile/web/ads-config.js', root), 'utf8');
const webPublisher = webAdsConfig.match(/publisherId:\s*['"]ca-pub-(\d{16})['"]/);
if (webPublisher) writeFileSync(new URL('ads.txt', output), 'google.com, pub-' + webPublisher[1] + ', DIRECT, f08c47fec0942fa0\n');
cpSync(web, new URL('play/', output), { recursive: true });
// These browser-only files can be configured without recompiling Dart.
for (const name of ['ads-config.js', 'web-ads.js']) {
  cpSync(new URL(`mobile/web/${name}`, root), new URL(`play/${name}`, output));
}
const index = new URL('play/index.html', output);
writeFileSync(index, readFileSync(index, 'utf8').replace(/<base href="[^"]*">/, '<base href="/play/">'));
const version = JSON.parse(readFileSync(new URL('version.json', web), 'utf8'));
const questions = ['questions', 'world-history', 'history-reading-questions', 'world-knowledge']
  .flatMap(name => JSON.parse(readFileSync(join(mobileAssets, `${name}.json`), 'utf8')));
const reflections = JSON.parse(readFileSync(join(mobileAssets, 'world-reflections.json'), 'utf8'));
const release = { version: version.version, build: version.build_number, builtAt: new Date().toISOString(),
  questionCount: new Set(questions.map(q => q.id)).size,
  reflectionCount: reflections.topics.reduce((sum, topic) => sum + topic.prompts.length, 0),
  reflectionTopics: reflections.topics.length, contentSha256: contentHash.digest('hex') };
writeFileSync(new URL('release.json', output), JSON.stringify(release, null, 2) + '\n');
console.log(`Website ready: ${fileURLToPath(output)}\nLearning homepage at /; public lessons at /learn/; full app at /play/.\n${release.questionCount} questions, ${release.reflectionCount} reflections, app ${release.version}+${release.build}.`);
