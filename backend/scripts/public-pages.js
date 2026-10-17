import { readFileSync } from 'node:fs';

const origin = 'https://sochaanaa.netlify.app';
// A small selection of distinct lessons, rather than every overlapping catalog entry.
export const publicLessonIds = [
  'reading-the-past', 'lumbini', 'malla-cities', 'regional-kingdoms',
  'festival-city', 'craft-and-art', 'mountains-and-rain', 'heritage-care',
];
const escape = value => String(value).replace(/[&<>"']/g, character => ({
  '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
})[character]);
const paragraphs = values => values.map(value => `<p>${escape(value)}</p>`).join('\n');
const list = values => `<ul>${values.map(value => `<li>${escape(value)}</li>`).join('')}</ul>`;

function page(path, title, description, body, { noindex = false } = {}) {
  return `<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="theme-color" content="#3457c9">
<title>${escape(title)} | SochaaNaa!</title>
<meta name="description" content="${escape(description)}">
${noindex ? '<meta name="robots" content="noindex, follow">' : ''}
<link rel="canonical" href="${origin}${path}">
<link rel="icon" href="/about/assets/logo.svg" type="image/svg+xml">
<link rel="stylesheet" href="/about/styles.css"><link rel="stylesheet" href="/reading.css">
</head><body><a class="skip-link" href="#main">Skip to content</a>
<header class="header wrap reading-header"><a class="brand" href="/" aria-label="SochaaNaa! home"><img src="/about/assets/logo.svg" width="46" height="46" alt="">SochaaNaa!</a>
<nav aria-label="Main navigation"><a href="/learn/">Read lessons</a><a href="/about/">About</a><a class="button button-small" href="/play/">Play in browser</a></nav></header>
<main id="main" class="wrap reading-main">${body}</main>
<footer class="wrap reading-footer"><a href="/">Home</a><a href="/learn/">Lessons</a><a href="/editorial/">Authors &amp; sources</a><a href="/contact/">Contact &amp; corrections</a><a href="/privacy/">Privacy</a></footer>
</body></html>\n`;
}

export function createPublicPages() {
  const library = JSON.parse(readFileSync(new URL('../../mobile/assets/learning-library.json', import.meta.url), 'utf8'));
  const workshops = JSON.parse(readFileSync(new URL('../../website/lesson-workshops.json', import.meta.url), 'utf8'));
  const lessons = publicLessonIds.map(id => {
    const lesson = library.lessons.find(item => item.id === id);
    if (!lesson?.sections?.length || !lesson.sourceIds?.length) throw new Error(`Incomplete public lesson: ${id}`);
    return lesson;
  });
  const sources = new Map(library.sources.map(source => [source.id, source]));
  function sourceLink(id) {
    const source = sources.get(id);
    if (!source || !/^https:\/\//.test(source.url)) throw new Error(`Missing or invalid public source: ${id}`);
    return `<a href="${escape(source.url)}">${escape(source.publisher)}: ${escape(source.title)}</a>`;
  }
  const card = lesson => `<article class="lesson-card"><h2><a href="/learn/${lesson.id}/">${escape(lesson.title)}</a></h2><p>${escape(lesson.subtitle)}</p><p>${escape(lesson.intro)}</p><a href="/learn/${lesson.id}/">Read the lesson</a></article>`;
  const pages = new Map();
  pages.set('/', page('/', 'Explore Nepal through evidence, places and stories',
    'Read lessons about Nepal’s history, heritage and geography, with explanations and source links. Then practise in the free quiz app.', `
<p class="eyebrow">Nepal · History · Culture · Geography</p>
<h1>A little curiosity.<br>A deeper understanding.</h1>
<p class="intro">Explore how we know Nepal’s past, why its landscapes change, and how communities care for living heritage. Start with a short lesson, follow the evidence, then test what you have learned.</p>
<div class="hero-actions"><a class="button" href="/learn/">Find a lesson</a><a class="text-link" href="/play/">Play in browser →</a></div>
<section aria-labelledby="start-title"><h2 id="start-title">Start with a question about evidence</h2>
<p>An inscription, an archaeological layer and a remembered story can describe the same place in different ways. A useful first step is to ask when each source was made and what it can actually establish.</p>
<p>At Lumbini, for example, a pillar and the remains beneath a temple answer different questions. A memorial can connect a place with an earlier event without being a record made at the moment that event happened.</p>
<p>Try separating three things in your notes: what you can observe, what a tradition describes, and what you infer. The lessons below put that distinction into practice.</p></section>
${lessons.slice(0, 2).map(card).join('\n')}
<section><h2>Connect places, people and landscapes</h2><p>Continue with Malla cities, the regional histories of Sinja and Lo, festivals, craft, altitude and the choices involved in rebuilding heritage.</p>${list(lessons.slice(2).map(lesson => lesson.title))}<a class="text-link" href="/learn/">Browse all eight lessons →</a></section>
<section><h2>Turn reading into practice</h2><p>After reading, close the lesson and explain one idea in your own words. Reopen the relevant section to check your explanation. In the quiz app, read the explanation after an answer and return to a source when something is unclear.</p><p>The browser app includes Nepal and world quizzes, timed practice and saved progress. Offline practice needs no account. Progress stays in your browser; clearing site data removes it. Nepal learning content also supports Nepali in the app.</p><a class="button" href="/play/">Open the quiz app</a></section>`));
  pages.set('/learn/', page('/learn/', 'Read and explore Nepal',
    'Eight short lessons on Nepal’s history, living heritage and landscapes, with references, takeaways and questions for reflection.', `
<p class="eyebrow">The reading room</p><h1>Follow a question.<br>Understand a little more.</h1>
<p class="intro">Read these lessons at your own pace. Each includes explanations, key terms, a question to think about and references you can follow.</p>
<p>Begin with evidence and Lumbini, then explore cities, regional histories, craft and landscapes. Historical evidence and religious traditions are described in their own contexts; a single date or monument rarely tells the whole story.</p>
${lessons.map(card).join('\n')}`));
  for (const [index, lesson] of lessons.entries()) {
    const path = `/learn/${lesson.id}/`;
    const next = lessons[(index + 1) % lessons.length];
    const workshop = workshops.lessons[lesson.id];
    if (!workshop?.steps?.length || workshop.questions?.length < 2 || workshop.comparison?.length < 2) {
      throw new Error(`Missing public workshop: ${lesson.id}`);
    }
    const workshopWords = [workshop.title, workshop.scenario, ...workshop.steps, workshop.exercise,
      ...workshop.comparison.flatMap(item => [item.supports, item.limit]),
      ...workshop.questions.flatMap(item => [item.question, item.answer])].join(' ').split(/\s+/).length;
    const minutes = Math.max(1, Math.ceil((lesson.wordCount + workshopWords) / 200));
    pages.set(path, page(path, lesson.title, lesson.subtitle, `
<p><a href="/learn/">← All lessons</a></p><article>
<p class="eyebrow">${escape(library.paths.find(item => item.id === lesson.path)?.title || 'Nepal')}</p>
<h1>${escape(lesson.title)}</h1><p class="intro">${escape(lesson.subtitle)}</p>
<p class="source-links">Published by ${escape(workshops.publisher)} · ${minutes} minute read, plus exercises<br>Workshop written with AI assistance · Updated <time datetime="${escape(workshops.updated)}">${escape(workshops.updated)}</time> · <a href="/editorial/#authorship">Authorship and review status</a></p>
<h2>What you will learn</h2>${list(lesson.goals)}<p>${escape(lesson.intro)}</p>
${lesson.sections.map(section => `<section><h2>${escape(section.title)}</h2>${paragraphs(section.paragraphs)}<p class="source-links">References: ${section.sources.map(sourceLink).join('; ')}.</p></section>`).join('\n')}
<section class="lesson-workshop" aria-labelledby="workshop-title"><p class="eyebrow">Work through an example</p><h2 id="workshop-title">${escape(workshop.title)}</h2><p>${escape(workshop.scenario)}</p><ol>${workshop.steps.map(step => `<li>${escape(step)}</li>`).join('')}</ol>
<h3>Compare the sources</h3><div class="source-comparison">${workshop.comparison.map(item => `<article><h4>${sourceLink(item.source)}</h4><p><strong>What it helps establish:</strong> ${escape(item.supports)}</p><p><strong>Its limits:</strong> ${escape(item.limit)}</p></article>`).join('\n')}</div>
<h3>Try it yourself</h3><p>${escape(workshop.exercise)}</p>
<h3>Check your reasoning</h3><p>Answer before opening each explanation. These questions are for practice and do not save a score.</p>${workshop.questions.map((item, number) => `<div class="reasoning-question"><h4>${number + 1}. ${escape(item.question)}</h4><details><summary>Show explanation ${number + 1}</summary><p>${escape(item.answer)}</p></details></div>`).join('\n')}</section>
<section><h2>Takeaways</h2>${list(lesson.takeaways)}</section>
${lesson.note ? `<p class="reading-note">${escape(lesson.note)}</p>` : ''}
<section><h2>Think it through</h2><p>${escape(lesson.reflection)}</p><p>Use an example from the lesson to support your answer. This is an open reflection question, with no score.</p></section>
<section><h2>Key terms</h2><dl>${lesson.glossary.map(item => `<dt>${escape(item.term)}</dt><dd>${escape(item.meaning)}</dd>`).join('')}</dl></section>
<section><h2>Sources and further reading</h2><ul>${lesson.sourceIds.map(id => `<li>${sourceLink(id)}</li>`).join('')}</ul><p>The original library records a review date of <time datetime="${escape(library.reviewed)}">${escape(library.reviewed)}</time>. The workshop update is separate; it does not certify an independent expert review of the whole lesson. <a href="/editorial/">Read the authorship and source notes</a>.</p><p>Found an error or an unclear explanation? <a href="/contact/#correction-form">Send a correction</a> with this lesson's title and the passage.</p></section></article>
<nav aria-label="Continue learning"><a href="/learn/${next.id}/">Next: ${escape(next.title)}</a><a class="button" href="/play/">Practise in the app</a></nav>`));
  }
  pages.set('/editorial/', page('/editorial/', 'Sources and corrections',
    'How to use the references, dates and historical distinctions in the SochaaNaa! learning library.', `
<p class="eyebrow">About the learning library</p><h1>Follow the sources.<br>Question the explanation.</h1>
<p class="intro">SochaaNaa! connects Nepal learning notes with quizzes and reflection. The public reading room shares a selection of the same lessons available in the app.</p>
<section id="authorship"><h2>Who publishes and writes these lessons?</h2><p>This site is owned by Anish Nepal and published as SochaaNaa!. The original library does not record individual author or reviewer bylines, so we do not attribute it to a named historian or specialist.</p>
<p>The worked examples, source comparisons and explained practice questions added on <time datetime="${escape(workshops.updated)}">${escape(workshops.updated)}</time> were written by an AI assistant for SochaaNaa!. They are educational interpretations of the linked material. Hypothetical scenarios and invented numbers are labelled in the exercises.</p>
<p><strong>Review status:</strong> the new exercises received an AI-assisted source comparison and consistency check during preparation. An independent human subject-specialist review has not been recorded. The linked institutions are sources, not authors, reviewers or endorsers of this website.</p></section>
<h2>How this edition was prepared</h2><ol><li>Start with the existing lesson and identify a reasoning skill it can teach.</li><li>Compare the relevant institutional descriptions, museum records or research information. Keep a source's claims distinct from our interpretation, and distinguish project objectives from completed results.</li><li>Write a worked example, identify what the sources cannot establish, and explain the answers to the practice questions.</li><li>Check that lessons and explanations can be read without an account or JavaScript, that internal links work, and that the layout fits phones and larger screens.</li></ol>
<p>These checks do not establish historical expertise, a field visit or independent peer review. When a source is incomplete or a claim remains uncertain, follow the underlying publication and treat that limitation as part of the lesson.</p>
<h2>Using the references</h2><p>Lessons link to their supporting sources next to the relevant sections and in a further-reading list. These include heritage organisations, museums and other named publishers. A reference provides context for a claim; it is not an endorsement of this website.</p>
<p>The lesson explanations, examples, takeaways and reflection questions help readers connect the material. They are learning aids and are not primary historical documents. Follow the linked publication when you need the underlying evidence or more detail.</p>
<h2>Dates and uncertainty</h2><p>The library records a review date of ${escape(library.reviewed)}. Republishing a lesson does not refresh that date. An ancient site, its surviving structures and the events remembered there may all have different dates. Religious traditions and disputed chronologies should be understood in their stated contexts.</p>
<h2>When something looks wrong</h2><p>Check the source alongside the exact lesson passage. A useful correction identifies the lesson title, the claim, a proposed correction and a supporting reference. Until an uncertainty is resolved, use the source directly and avoid treating the quiz answer as the final authority.</p>
<p><a class="button" href="/contact/">Send a correction or question</a></p><p>Reports go privately to the site's publisher through its website form. Sending a report does not automatically change a lesson. A correction should be checked against the cited evidence before publication; substantial published changes should be recorded here with their dates.</p>
<h2>Edition notes</h2><ul><li><time datetime="${escape(workshops.updated)}">17 October 2026</time>: added eight worked examples, source comparisons and sixteen questions with explained answers; disclosed workshop authorship and review limits; added a corrections form.</li><li><time datetime="${escape(library.reviewed)}">${escape(library.reviewed)}</time>: review date recorded in the original app library, retained separately from this website update.</li></ul>
<p>See <a href="/about/">About SochaaNaa!</a> for app features and photograph credits, or return to the <a href="/learn/">reading room</a>.</p>`));
  pages.set('/contact/', page('/contact/', 'Contact and corrections',
    'Send SochaaNaa! a correction, source suggestion or question about a lesson.', `
<p class="eyebrow">Help improve the learning library</p><h1>Contact &amp; corrections</h1>
<p class="intro">Found a mistake, a broken source link or an explanation that needs work? Send the publisher a specific report using this form.</p>
<p>Include the lesson title or page address, the relevant passage and your proposed correction. A supporting source helps us assess the claim. For a general question, select that option and describe what you need.</p>
<form id="correction-form" class="correction-form" name="learning-corrections" method="POST" action="/contact/thanks/" data-netlify="true" netlify-honeypot="bot-field">
<input type="hidden" name="form-name" value="learning-corrections">
<p hidden><label>Leave this empty <input name="bot-field" tabindex="-1" autocomplete="off"></label></p>
<p><label for="report-kind">What would you like to send?</label><select id="report-kind" name="kind"><option value="correction">Lesson correction</option><option value="broken-source">Broken source link</option><option value="question">General question</option><option value="privacy">Privacy request</option></select></p>
<p><label for="report-page">Lesson title or page address (optional)</label><input id="report-page" name="page" type="text" maxlength="500" placeholder="For example: Lumbini: a place with many layers"></p>
<p><label for="report-message">Your correction or question (required)</label><textarea id="report-message" name="message" required minlength="10" maxlength="5000" rows="7" aria-describedby="message-help"></textarea><span id="message-help" class="field-help">Quote the relevant passage and explain what should change. Please do not include passwords or sensitive personal information.</span></p>
<p><label for="report-source">Supporting source address (optional)</label><input id="report-source" name="source" type="url" maxlength="1500" placeholder="https://"></p>
<p><label for="report-email">Email for a reply (optional)</label><input id="report-email" name="email" type="email" autocomplete="email" maxlength="254" aria-describedby="email-help"><span id="email-help" class="field-help">Leave this blank to send a report without a reply address. A response time is not guaranteed.</span></p>
<p class="field-help">Submitting sends these fields to SochaaNaa!'s private Netlify Forms inbox. Your report is not published as a comment. See <a href="/privacy/#contact-reports">how contact reports are handled</a>.</p>
<button class="button" type="submit">Send report</button></form>
<p><a href="/editorial/">Read the authorship and corrections policy</a></p>`));
  pages.set('/contact/thanks/', page('/contact/thanks/', 'Report submission',
    'Return to the learning library after submitting a report.', `
<h1>Thank you for helping improve the lessons</h1><p>If you arrived here after submitting the form successfully, your report has been sent to the publisher's inbox. It is not published on the website.</p><p>Submitting a correction does not mean it has been verified or applied. If you provided an email address, the publisher can use it to ask for clarification or reply.</p><p><a class="button" href="/learn/">Return to the lessons</a></p><p><a href="/contact/">Send another report</a></p>`, { noindex: true }));
  return pages;
}

export function publicSitemap(pages) {
  const paths = [...pages.keys(), '/about/', '/privacy/', '/play/'].filter(path => path !== '/contact/thanks/');
  return `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${paths.map(path => `  <url><loc>${origin}${path}</loc></url>`).join('\n')}\n</urlset>\n`;
}
