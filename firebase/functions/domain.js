import { randomInt } from 'node:crypto';

export const provinces = ['Koshi', 'Madhesh', 'Bagmati', 'Gandaki', 'Lumbini', 'Karnali', 'Sudurpashchim'];
export function periodWindow(period, now) {
  const offset = 345 * 60000;
  const local = new Date(now + offset);
  const midnight = Date.UTC(local.getUTCFullYear(), local.getUTCMonth(), local.getUTCDate());
  const start = period === 'monthly'
    ? Date.UTC(local.getUTCFullYear(), local.getUTCMonth(), 1)
    : midnight - ((local.getUTCDay() + 6) % 7) * 86400000;
  const end = period === 'monthly'
    ? Date.UTC(local.getUTCFullYear(), local.getUTCMonth() + 1, 1) : start + 7 * 86400000;
  return { startsAt: start - offset, resetsAt: end - offset, key: `${period}-${start - offset}` };
}

// Explicit allowlist: the offline bank contains answers, lessons and hints.
export function publicQuestion(q) {
  return Object.fromEntries(Object.entries({
    id: q.id, category: q.category, prompt: q.prompt, choices: q.choices,
    difficulty: q.difficulty ?? 1, kind: q.kind ?? 'knowledge', xpReward: 10,
    imageUrl: q.image ?? null, imageAlt: q.alt ?? null, imageCredit: q.credit ?? null,
    revealImageAfterAnswer: q.revealImageAfterAnswer ?? false,
    calendar: q.calendar ?? null, region: q.region ?? null,
  }));
}

export function feedback(q, choice) {
  return {
    correct: choice === q.correct, correctIndex: q.correct,
    explanation: q.explanation ?? '', sourceUrl: q.source ?? null,
    facts: q.facts ?? [], interestingFact: q.interestingFact ?? null,
    yearDate: q.yearDate ?? null, relatedPerson: q.relatedPerson ?? null,
    relatedPlace: q.relatedPlace ?? null,
  };
}

export function pickQuestions(bank, chapters, category, count) {
  const children = new Set(chapters.filter(c => c.parent_id === category).map(c => c.id));
  const pool = bank.filter(q => !category || q.category === category || children.has(q.category));
  for (let i = pool.length - 1; i > 0; i--) {
    const j = randomInt(i + 1);
    [pool[i], pool[j]] = [pool[j], pool[i]];
  }
  return pool.slice(0, count);
}
