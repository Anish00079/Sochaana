import { mkdirSync, writeFileSync } from 'node:fs';
import { createPublicPages, publicLessonIds } from './public-pages.js';

const origin = 'https://sochaanaa.netlify.app';
const siteUrl = `${origin}/`;
const report = { checkedAt: new Date().toISOString(), siteUrl, pages: [], checks: {}, searchConsole: {
  status: 'not_checked', reason: 'No SEARCH_CONSOLE_ACCESS_TOKEN is configured. Public HTTP checks do not establish Google indexing or crawler access.'
} };
const get = async path => {
  const response = await fetch(new URL(path, origin), { signal: AbortSignal.timeout(30000) });
  return { response, html: await response.text() };
};
const [robots, sitemap, verification, ads] = await Promise.all([
  get('/robots.txt'), get('/sitemap.xml'), get('/google53b357faf493681c.html'), get('/play/ads-config.js'),
]);
report.checks = {
  robotsReachable: robots.response.status === 200,
  // The site's intentionally simple policy is checked exactly, rather than
  // pretending this is a general robots.txt parser.
  robotsAllowsAll: /^User-agent:\s*\*\s*\nAllow:\s*\/\s*(?:\n|$)/m.test(robots.html) && !/^Disallow:\s*\S+/mi.test(robots.html),
  robotsListsSitemap: robots.html.includes(`Sitemap: ${origin}/sitemap.xml`),
  sitemapReachable: sitemap.response.status === 200,
  verificationFilePresent: verification.response.status === 200 && verification.html.trim() === 'google-site-verification: google53b357faf493681c.html',
  websiteAdsDisabled: ads.response.status === 200 && /enabled:\s*false/.test(ads.html),
  successPageExcluded: !sitemap.html.includes('/contact/thanks/'),
};
const paths = [...createPublicPages().keys(), '/about/', '/privacy/'];
for (const path of paths) {
  const { response, html } = await get(path);
  const isLesson = publicLessonIds.some(id => path === `/learn/${id}/`);
  const isSuccess = path === '/contact/thanks/';
  const noindex = /<meta\b[^>]*name=["']robots["'][^>]*content=["'][^"']*(?:noindex|none)/i.test(html)
    || /(?:noindex|none)/i.test(response.headers.get('x-robots-tag') || '');
  const canonical = html.match(/<link\b[^>]*rel=["']canonical["'][^>]*href=["']([^"']+)/i)?.[1];
  const text = html.replace(/<script\b[^>]*>[\s\S]*?<\/script>/gi, '').replace(/<style\b[^>]*>[\s\S]*?<\/style>/gi, '').replace(/<[^>]*>/g, ' ').replace(/\s+/g, ' ').trim();
  const result = { path, httpStatus: response.status, finalUrl: response.url, canonical: canonical || null,
    noindex, inSitemap: sitemap.html.includes(`<loc>${origin}${path}</loc>`), readableWords: text.split(/\s+/).length,
    ...(isLesson ? { workedExample: html.includes('class="lesson-workshop"'), answerCount: (html.match(/class="reasoning-question"/g) || []).length } : {}),
  };
  result.pass = response.status === 200 && response.url === `${origin}${path}`
    && (isSuccess ? noindex && !result.inSitemap : !noindex && result.inSitemap)
    && (!createPublicPages().has(path) || canonical === `${origin}${path}`)
    && (!isLesson || result.workedExample && result.answerCount === 2);
  report.pages.push(result);
}
const missing = await get('/learn/does-not-exist-audit/');
report.checks.unknownLessonIs404 = missing.response.status === 404;
const index = await fetch(`${origin}/index.html`, { redirect: 'manual', signal: AbortSignal.timeout(30000) });
report.checks.indexRedirectsHome = [301, 308].includes(index.status) && new URL(index.headers.get('location') || '/missing', origin).href === siteUrl;

const token = process.env.SEARCH_CONSOLE_ACCESS_TOKEN;
if (token) {
  const headers = { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' };
  report.searchConsole = { status: 'checking', inspections: [], sitemapSubmitted: false };
  for (const path of ['/', ...publicLessonIds.map(id => `/learn/${id}/`)]) {
    const response = await fetch('https://searchconsole.googleapis.com/v1/urlInspection/index:inspect', {
      method: 'POST', headers, signal: AbortSignal.timeout(30000),
      body: JSON.stringify({ inspectionUrl: `${origin}${path}`, siteUrl, languageCode: 'en-US' }),
    });
    if (!response.ok) {
      report.searchConsole.status = 'blocked';
      report.searchConsole.reason = `URL Inspection returned HTTP ${response.status}; check property permissions, OAuth scope and API access.`;
      break;
    }
    const data = await response.json();
    report.searchConsole.inspections.push({ path, ...data.inspectionResult?.indexStatusResult });
  }
  if (report.searchConsole.status === 'checking') report.searchConsole.status = 'checked';
  if (process.argv.includes('--submit-sitemap') && report.searchConsole.status === 'checked') {
    const response = await fetch(`https://www.googleapis.com/webmasters/v3/sites/${encodeURIComponent(siteUrl)}/sitemaps/${encodeURIComponent(`${origin}/sitemap.xml`)}`, {
      method: 'PUT', headers, signal: AbortSignal.timeout(30000),
    });
    report.searchConsole.sitemapSubmitted = response.ok;
    report.searchConsole.sitemapHttpStatus = response.status;
  }
}
report.publicChecksPassed = report.pages.every(page => page.pass) && Object.values(report.checks).every(Boolean);
const destination = new URL('../../tmp/public-site-audit.json', import.meta.url);
mkdirSync(new URL('./', destination), { recursive: true });
writeFileSync(destination, JSON.stringify(report, null, 2) + '\n');
console.log(JSON.stringify(report, null, 2));
if (!report.publicChecksPassed) process.exitCode = 1;
