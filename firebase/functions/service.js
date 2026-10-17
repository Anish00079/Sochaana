import { HttpsError } from 'firebase-functions/v2/https';
import { FieldValue, Timestamp } from 'firebase-admin/firestore';
import { feedback, periodWindow, pickQuestions, provinces, publicQuestion } from './domain.js';

const fail = (code, message) => { throw new HttpsError(code, message); };
function input(data, keys) {
  if (!data || typeof data !== 'object' || Array.isArray(data) || Object.keys(data).some(k => !keys.includes(k))) {
    fail('invalid-argument', 'Unexpected request fields.');
  }
}
function id(value) {
  if (typeof value !== 'string' || !/^[a-zA-Z0-9_-]{1,100}$/.test(value)) fail('invalid-argument', 'Invalid ID.');
  return value;
}
function owned(snapshot, uid) {
  if (!snapshot.exists || snapshot.data().uid !== uid) fail('not-found', 'Quiz not found.');
  return snapshot.data();
}

export function createService(db, catalog, clock = Date.now) {
  const playerRef = uid => db.collection('leaderboard').doc(uid);
  const sessionRef = sessionId => db.collection('quizSessions').doc(id(sessionId));
  const entryRef = (period, now, uid) => db.collection('seasons').doc(periodWindow(period, now).key).collection('entries').doc(uid);
  const profile = data => ({ ...data, displayName: data.name, xp: data.score, isGuest: true });
  const view = (ref, s) => ({ id: ref.id, expiresAt: s.expiresAt, questions: s.questions.map(publicQuestion), answeredQuestionIds: Object.keys(s.answers) });

  return {
    async register(uid, data) {
      input(data, ['displayName', 'province']);
      const name = typeof data.displayName === 'string' ? data.displayName.trim() : '';
      if (name.length < 2 || name.length > 30 || /[\x00-\x1f\x7f]/.test(name) || !provinces.includes(data.province)) {
        fail('invalid-argument', 'Choose a name (2–30 characters) and province.');
      }
      return db.runTransaction(async tx => {
        const ref = playerRef(uid), saved = await tx.get(ref);
        if (saved.exists) return profile(saved.data());
        const player = { id: uid, name, province: data.province, score: 0, quizzesPlayed: 0, createdAt: clock() };
        tx.create(ref, player);
        return profile(player);
      });
    },
    async profile(uid, data) {
      input(data, []);
      const saved = await playerRef(uid).get();
      if (!saved.exists) fail('not-found', 'Create your player profile first.');
      return profile(saved.data());
    },
    async startQuiz(uid, data) {
      input(data, ['category', 'count']);
      const category = data.category == null ? null : id(data.category);
      const count = data.count ?? 10;
      if (!Number.isInteger(count) || count < 1 || count > 10) fail('invalid-argument', 'Choose 1–10 questions.');
      const questions = pickQuestions(catalog.questions, catalog.chapters, category, count);
      if (!questions.length) fail('not-found', 'No published questions in this category.');
      const ref = db.collection('quizSessions').doc();
      return db.runTransaction(async tx => {
        const player = await tx.get(playerRef(uid));
        if (!player.exists) fail('failed-precondition', 'Create your player profile first.');
        const controlRef = db.collection('quizControls').doc(uid);
        const control = (await tx.get(controlRef)).data();
        const now = clock();
        if (control?.sessionId) {
          const previousRef = sessionRef(control.sessionId);
          const previous = (await tx.get(previousRef)).data();
          if (previous && !previous.completed && previous.expiresAt > now && previous.category === category && previous.count === count) {
            return view(previousRef, previous);
          }
        }
        if (control && now - control.startedAt < 30000) fail('resource-exhausted', 'Please wait a few seconds before starting another quiz.');
        const session = { uid, category, count, questions, answers: {}, createdAt: now, expiresAt: now + 15 * 60000, completed: false,
          deleteAfter: Timestamp.fromMillis(now + 30 * 86400000) };
        tx.create(ref, session);
        tx.set(controlRef, { sessionId: ref.id, startedAt: now });
        return view(ref, session);
      });
    },
    async quiz(uid, data) {
      input(data, ['quizId']);
      const ref = sessionRef(data.quizId);
      return view(ref, owned(await ref.get(), uid));
    },
    async answer(uid, data) {
      input(data, ['quizId', 'questionId', 'choice']);
      id(data.questionId);
      if (!Number.isInteger(data.choice) || data.choice < 0 || data.choice > 3) fail('invalid-argument', 'Invalid answer.');
      const ref = sessionRef(data.quizId);
      return db.runTransaction(async tx => {
        const session = owned(await tx.get(ref), uid);
        const question = session.questions.find(q => q.id === data.questionId);
        if (!question || data.choice >= question.choices.length) fail('invalid-argument', 'Question or choice is not in this quiz.');
        const existing = session.answers[data.questionId];
        if (existing) {
          if (existing.choice !== data.choice) fail('already-exists', 'This answer is already locked.');
          return { ...feedback(question, data.choice), xpAwarded: 0, replayed: true };
        }
        const now = clock();
        if (now >= session.expiresAt) fail('deadline-exceeded', 'This quiz has expired. Start a new round.');
        const pRef = playerRef(uid), player = (await tx.get(pRef)).data();
        if (!player) fail('failed-precondition', 'Player profile missing.');
        const masteryRef = pRef.collection('mastery').doc(data.questionId);
        const mastered = await tx.get(masteryRef);
        const result = feedback(question, data.choice);
        const xpAwarded = result.correct && !mastered.exists ? 10 : 0;
        const answers = { ...session.answers, [data.questionId]: { choice: data.choice, correct: result.correct, at: now } };
        const completed = Object.keys(answers).length === session.questions.length;
        if (xpAwarded) {
          tx.create(masteryRef, { earnedAt: now });
          for (const period of ['weekly', 'monthly']) {
            tx.set(entryRef(period, now, uid), { id: uid, displayName: player.name, province: player.province, xp: FieldValue.increment(10) }, { merge: true });
          }
        }
        tx.update(pRef, { score: FieldValue.increment(xpAwarded), quizzesPlayed: FieldValue.increment(completed ? 1 : 0) });
        tx.update(ref, { answers, completed });
        return { ...result, xpAwarded, replayed: false };
      });
    },
    async results(uid, data) {
      input(data, ['quizId']);
      const session = owned(await sessionRef(data.quizId).get(), uid);
      if (!session.completed && clock() < session.expiresAt) fail('failed-precondition', 'Finish the quiz first.');
      const correct = Object.values(session.answers).filter(a => a.correct).length;
      return { score: correct * 10, total: session.questions.length, answered: Object.keys(session.answers).length,
        questions: session.questions.map(q => ({ ...publicQuestion(q), ...feedback(q, session.answers[q.id]?.choice), yourChoice: session.answers[q.id]?.choice ?? null })) };
    },
    async leaderboard(uid, data) {
      input(data, ['period', 'province']);
      const period = data.period ?? 'monthly';
      if (!['weekly', 'monthly', 'all'].includes(period) || (data.province != null && !provinces.includes(data.province))) fail('invalid-argument', 'Invalid leaderboard filter.');
      const now = clock(), window = periodWindow(period === 'all' ? 'monthly' : period, now);
      const collection = period === 'all' ? db.collection('leaderboard') : db.collection('seasons').doc(window.key).collection('entries');
      const field = period === 'all' ? 'score' : 'xp';
      let query = collection.where(field, '>', 0);
      if (data.province) query = query.where('province', '==', data.province);
      // One snapshot keeps counts, list and pinned rank consistent during updates.
      return db.runTransaction(async tx => {
        const entriesSnap = await tx.get(query.orderBy(field, 'desc').limit(50));
        const total = await tx.get(query.count());
        const p = await tx.get(playerRef(uid));
        const mine = await tx.get(collection.doc(uid));
        const map = d => period === 'all' ? { id: d.id, displayName: d.name, province: d.province, xp: d.score } : d;
        let rank = 0, last = -1;
        const entries = entriesSnap.docs.map((doc, i) => {
          const value = map(doc.data());
          if (value.xp !== last) rank = i + 1;
          last = value.xp;
          return { ...value, rank };
        });
        const value = mine.exists ? map(mine.data()) : null;
        const outsideProvince = Boolean(data.province && p.exists && p.data().province !== data.province);
        const ahead = value?.xp > 0 && !outsideProvince
          ? await tx.get(query.where(field, '>', value.xp).count()) : null;
        const me = p.exists ? { id: uid, displayName: p.data().name, province: p.data().province,
          xp: value?.xp ?? 0, rank: ahead ? ahead.data().count + 1 : null, outsideProvince } : null;
        return { period, province: data.province ?? null, startsAt: window.startsAt, resetsAt: window.resetsAt,
          serverNow: now, timezone: 'Asia/Kathmandu', entries, totalPlayers: total.data().count, me };
      });
    },
  };
}
