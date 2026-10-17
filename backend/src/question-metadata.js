import { readFileSync } from 'node:fs';

const reviewed = JSON.parse(readFileSync(new URL('../content/question-metadata.json', import.meta.url), 'utf8'));

// A missing historical detail is unknown, not an invitation to infer a fact.
export function questionMetadata(q) {
  const result = {
    difficulty: q.difficulty ?? 1,
    interestingFact: q.interestingFact ?? q.facts?.[0]?.text ?? null,
    yearDate: q.yearDate ?? null,
    relatedPerson: q.relatedPerson ?? null,
    relatedPlace: q.relatedPlace ?? null,
    hint: q.hint ?? null,
    xpReward: 10,
    ...reviewed[q.id],
  };
  if (!Number.isInteger(result.difficulty) || result.difficulty < 1 || result.difficulty > 5 || result.xpReward !== 10) {
    throw new Error(`Invalid question metadata: ${q.id}`);
  }
  return result;
}

// Only return these fields after grading (or once a multiplayer round ends).
export const answerMetadata = q => ({
  interestingFact: q.interesting_fact,
  yearDate: q.year_date,
  relatedPerson: q.related_person,
  relatedPlace: q.related_place,
});
