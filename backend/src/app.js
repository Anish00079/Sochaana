import express from 'express';
import { readFileSync } from 'node:fs';
import cors from 'cors';
import helmet from 'helmet';
import rateLimit from 'express-rate-limit';
import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { z } from 'zod';
import { createHash, randomBytes, randomUUID } from 'node:crypto';
import { createServer } from 'node:http';
import { fileURLToPath } from 'node:url';
import { Server } from 'socket.io';
import { provinces } from './db.js';
import { MAX_QUESTIONS, PASS_MARK, roundResult } from './quiz-rules.js';
import { seasonalLeaderboard } from './leaderboard.js';
import { answerMetadata } from './question-metadata.js';

const fail = (status, message) => { throw Object.assign(new Error(message), { status }); };
const credentials = z.object({ email: z.email().max(254).transform(v => v.toLowerCase()), password: z.string().min(10).max(72).refine(v => Buffer.byteLength(v, 'utf8') <= 72, 'Password must be at most 72 bytes') });
const selection = z.object({ category: z.string().max(80).optional(), count: z.number().int().min(1).max(MAX_QUESTIONS).default(MAX_QUESTIONS) }).strict();
const guestKey = z.string().regex(/^[a-f0-9]{64}$/);
const hashGuestKey = key => createHash('sha256').update(key).digest('hex');
const revealImageAfterAnswerIds = new Set(['atlas-questions', 'world-history', 'history-reading-questions', 'world-knowledge']
  .flatMap(name => JSON.parse(readFileSync(new URL(`../content/${name}.json`, import.meta.url), 'utf8')))
  .filter(q => q.revealImageAfterAnswer).map(q => q.id));
const publicQuestion = q => ({ id: q.id, category: q.category_id, prompt: q.prompt, choices: JSON.parse(q.choices), imageUrl: q.image_url, imageAlt: q.image_alt, imageCredit: q.image_credit, difficulty: q.difficulty, hint: q.hint, xpReward: q.xp_reward, language: q.language, knowledgeType: q.knowledge_type, revealImageAfterAnswer: revealImageAfterAnswerIds.has(q.id) });

export function createBackend({ db, secret, origins = ['http://localhost:5173'], production = false, trustProxy = 0, now = Date.now }) {
  if (!secret || secret.length < 32 || secret.startsWith('replace-')) throw new Error('Run npm run setup to generate JWT_SECRET.');
  // SQL strings are fixed by the application; reuse compiled statements per database.
  const statements = new Map();
  const prepare = sql => {
    if (!statements.has(sql)) statements.set(sql, db.prepare(sql));
    return statements.get(sql);
  };
  const app = express();
  app.set('trust proxy', trustProxy);
  const server = createServer(app);
  const originAllowed = origin => !origin || origins.includes(origin);
  const corsOptions = { origin(origin, cb) { cb(originAllowed(origin) ? null : Object.assign(new Error('Origin not allowed'), { status: 403 }), originAllowed(origin)); } };
  const io = new Server(server, { cors: corsOptions, maxHttpBufferSize: 16384, allowRequest: (req, cb) => cb(null, originAllowed(req.headers.origin)) });
  app.disable('x-powered-by');
  app.use((req, res, next) => {
    req.requestId = randomUUID();
    res.setHeader('X-Request-Id', req.requestId);
    next();
  });
  app.use(helmet({ crossOriginResourcePolicy: { policy: 'cross-origin' } }));
  app.use(cors(corsOptions));
  app.use(['/api', '/health'], (req, res, next) => { res.setHeader('Cache-Control', 'no-store'); next(); });
  app.use(express.json({ limit: '16kb' }));
  const limitOptions = { standardHeaders: 'draft-8', legacyHeaders: false, message: { error: 'Too many requests. Please wait and try again.' } };
  app.use('/api', rateLimit({ ...limitOptions, windowMs: 60000, limit: 180 }));
  const authLimit = rateLimit({ ...limitOptions, windowMs: 15 * 60000, limit: 30 });
  app.use('/api/auth', authLimit);
  app.use('/media', express.static(fileURLToPath(new URL('../media', import.meta.url)), { dotfiles: 'deny', index: false }));

  const profile = id => {
    const row = prepare(`SELECT p.id,p.display_name AS displayName,p.country,p.province,
      EXISTS(SELECT 1 FROM guest_credentials g WHERE g.player_id=p.id) AS isGuest,
      (SELECT COUNT(*) * 10 FROM mastery m WHERE m.player_id=p.id) AS xp FROM players p WHERE p.id=?`).get(id);
    return row ? { ...row, isGuest: Boolean(row.isGuest) } : row;
  };
  const factsFor = id => JSON.parse(prepare('SELECT facts FROM question_details WHERE question_id=?').get(id)?.facts || '[]');
  const sign = id => jwt.sign({}, secret, { subject: id, expiresIn: '7d', issuer: 'nepal-quiz', audience: 'nepal-quiz-app' });
  function verify(token) {
    try {
      const payload = jwt.verify(token, secret, { algorithms: ['HS256'], issuer: 'nepal-quiz', audience: 'nepal-quiz-app' });
      if (!prepare('SELECT 1 FROM players WHERE id=?').get(payload.sub)) fail(401, 'Account not found');
      return payload;
    } catch { fail(401, 'Sign in required'); }
  }
  const auth = (req, res, next) => {
    try { req.playerId = verify(req.headers.authorization?.replace(/^Bearer /, '')).sub; next(); } catch (e) { next(e); }
  };
  const member = (code, id) => prepare('SELECT 1 FROM room_members WHERE room_code=? AND player_id=?').get(code, id);
  function requireRoom(code, id) {
    const room = prepare('SELECT * FROM rooms WHERE code=?').get(code);
    if (!room || !member(code, id)) fail(404, 'Room not found');
    return room;
  }
  function getSession(id, playerId) {
    const session = prepare('SELECT * FROM sessions WHERE id=?').get(id);
    if (!session || (session.player_id !== playerId && !(session.room_code && member(session.room_code, playerId)))) fail(404, 'Quiz not found');
    return session;
  }
  function pickQuestions(category, count) {
    if (category && !prepare('SELECT 1 FROM categories WHERE id=?').get(category)) fail(400, 'Unknown category');
    const questions = prepare('SELECT * FROM questions WHERE published=1 AND (? IS NULL OR category_id IN (SELECT id FROM categories WHERE id=? OR parent_id=?)) ORDER BY random() LIMIT ?').all(category ?? null, category ?? null, category ?? null, count);
    if (!questions.length) fail(409, 'This category has no published questions yet');
    return questions;
  }
  function newSession(playerId, roomCode, questions) {
    const id = randomUUID();
    prepare('INSERT INTO sessions(id,player_id,room_code,expires_at) VALUES (?,?,?,?)').run(id, playerId, roomCode, now() + 15 * 60000);
    const insert = prepare('INSERT INTO session_questions VALUES (?,?,?)');
    questions.forEach((q, i) => insert.run(id, q.id, i));
    return id;
  }
  function sessionQuestions(id) {
    return prepare('SELECT q.*,d.facts AS facts_json FROM session_questions sq JOIN questions q ON q.id=sq.question_id LEFT JOIN question_details d ON d.question_id=q.id WHERE sq.session_id=? ORDER BY sq.position').all(id);
  }
  function completeRoom(code) {
    const session = prepare('SELECT * FROM sessions WHERE room_code=?').get(code);
    if (!session) return;
    const total = prepare('SELECT COUNT(*) AS n FROM session_questions WHERE session_id=?').get(session.id).n;
    const players = prepare('SELECT COUNT(*) AS n FROM room_members WHERE room_code=?').get(code).n;
    const answered = prepare('SELECT COUNT(*) AS n FROM answers WHERE session_id=?').get(session.id).n;
    if (session.expires_at <= now() || answered === total * players) prepare("UPDATE rooms SET status='completed' WHERE code=?").run(code);
  }
  function roomView(code) {
    completeRoom(code);
    const room = prepare('SELECT * FROM rooms WHERE code=?').get(code);
    const session = prepare('SELECT id,expires_at AS expiresAt FROM sessions WHERE room_code=?').get(code);
    const members = prepare(`SELECT p.id,p.display_name AS displayName,
      COUNT(a.question_id) AS answered,COALESCE(SUM(a.correct),0)*10 AS score
      FROM room_members m JOIN players p ON p.id=m.player_id
      LEFT JOIN answers a ON a.player_id=p.id AND a.session_id=?
      WHERE m.room_code=? GROUP BY p.id ORDER BY score DESC,p.display_name,p.id`).all(session?.id ?? null, code);
    // During play reveal progress only. Scores and correct answers arrive when everyone finishes.
    if (room.status !== 'completed') members.forEach(p => { delete p.score; });
    else {
      const total = prepare('SELECT COUNT(*) n FROM session_questions WHERE session_id=?').get(session.id).n;
      members.forEach(p => Object.assign(p, roundResult(p.score / 10, total)));
    }
    return { code, hostId: room.host_id, status: room.status, category: room.category_id, session: session ?? null, players: members };
  }
  const broadcast = code => io.to(code).emit('room:update', roomView(code));

  app.get('/health', (req, res) => { prepare('SELECT 1').get(); res.json({ status: 'ok', database: 'ok' }); });
  app.get('/', (req, res) => res.json({ service: 'nepal-quest', message: 'SochaaNaa! backend. Enter this server address in the app to play together.', health: '/health' }));
  app.get('/api/config', (req, res) => res.json({ service: 'nepal-quest', apiVersion: 1, countries: [{ code: 'NP', name: 'Nepal' }], provinces, modes: ['general', 'subject', 'friends'], lessonsRequired: false, maxQuestions: MAX_QUESTIONS, passMark: PASS_MARK }));
  app.get('/api/categories', (req, res) => res.json(prepare(`SELECT c.*,(SELECT COUNT(*) FROM questions q WHERE q.published=1 AND q.category_id IN (SELECT id FROM categories WHERE id=c.id OR parent_id=c.id)) AS questionCount FROM categories c ORDER BY c.id`).all()));
  app.post('/api/auth/register', async (req, res) => {
    const input = credentials.extend({ displayName: z.string().trim().min(2).max(40), province: z.enum(provinces) }).strict().parse(req.body);
    if (prepare('SELECT 1 FROM players WHERE email=?').get(input.email)) fail(409, 'Email already registered');
    const hash = await bcrypt.hash(input.password, 12);
    const id = randomUUID();
    // Recheck after asynchronous hashing to handle concurrent registration of the same address.
    if (prepare('SELECT 1 FROM players WHERE email=?').get(input.email)) fail(409, 'Email already registered');
    prepare('INSERT INTO players(id,email,password_hash,display_name,province) VALUES (?,?,?,?,?)').run(id, input.email, hash, input.displayName, input.province);
    res.status(201).json({ token: sign(id), player: profile(id) });
  });
  app.post('/api/auth/guest', (req, res) => {
    const input = z.object({ guestKey, displayName: z.string().trim().min(2).max(40), province: z.enum(provinces) }).strict().parse(req.body);
    const keyHash = hashGuestKey(input.guestKey);
    const result = db.transaction(() => {
      const existing = prepare('SELECT player_id FROM guest_credentials WHERE key_hash=?').get(keyHash);
      if (existing) return { id: existing.player_id, created: false };
      const id = randomUUID();
      // Internal non-email placeholder satisfies the legacy NOT NULL column.
      // No password exists, and this value cannot pass the email login validator.
      prepare('INSERT INTO players(id,email,password_hash,display_name,province) VALUES (?,?,?,?,?)').run(id, `guest:${id}`, '', input.displayName, input.province);
      prepare('INSERT INTO guest_credentials(player_id,key_hash,created_at) VALUES (?,?,?)').run(id, keyHash, now());
      return { id, created: true };
    })();
    res.status(result.created ? 201 : 200).json({ token: sign(result.id), player: profile(result.id) });
  });
  app.post('/api/auth/guest/session', (req, res) => {
    const input = z.object({ guestKey }).strict().parse(req.body);
    const guest = prepare('SELECT player_id FROM guest_credentials WHERE key_hash=?').get(hashGuestKey(input.guestKey));
    if (!guest) fail(401, 'This guest profile is unavailable. Check that you are using the same quiz server.');
    res.json({ token: sign(guest.player_id), player: profile(guest.player_id) });
  });
  const dummyHash = bcrypt.hashSync('unused-login-timing-padding', 12);
  app.post('/api/auth/login', async (req, res) => {
    const input = credentials.strict().parse(req.body);
    const player = prepare('SELECT * FROM players WHERE email=?').get(input.email);
    const valid = await bcrypt.compare(input.password, player?.password_hash ?? dummyHash);
    if (!valid || !player) fail(401, 'Invalid email or password');
    res.json({ token: sign(player.id), player: profile(player.id) });
  });
  app.get('/api/me', auth, (req, res) => res.json(profile(req.playerId)));
  app.get('/api/leaderboard/season', (req, res) => {
    const input = z.object({
      period: z.enum(['weekly', 'monthly']).default('monthly'),
      province: z.enum(provinces).optional(),
      limit: z.coerce.number().int().min(1).max(100).default(50),
    }).strict().parse(req.query);
    const playerId = req.headers.authorization
      ? verify(req.headers.authorization.replace(/^Bearer /, '')).sub : null;
    res.json(seasonalLeaderboard(db, { ...input, playerId, now: now() }));
  });
  app.get('/api/leaderboard', (req, res) => {
    const input = z.object({ country: z.literal('NP').default('NP'), province: z.enum(provinces).optional(), limit: z.coerce.number().int().min(1).max(100).default(50) }).strict().parse(req.query);
    res.json(prepare(`SELECT p.id,p.display_name AS displayName,p.country,p.province,COUNT(m.question_id)*10 AS xp,
      DENSE_RANK() OVER (ORDER BY COUNT(m.question_id) DESC) AS rank
      FROM players p LEFT JOIN mastery m ON p.id=m.player_id
      WHERE p.country=? AND (? IS NULL OR p.province=?) GROUP BY p.id
      ORDER BY xp DESC,p.display_name,p.id LIMIT ?`).all(input.country, input.province ?? null, input.province ?? null, input.limit));
  });
  app.get('/api/lessons/:category', (req, res) => {
    res.json(prepare('SELECT q.id,q.prompt,q.lesson,q.image_url AS imageUrl,q.image_alt AS imageAlt,q.image_credit AS imageCredit,q.source_url AS sourceUrl,q.knowledge_type AS knowledgeType,d.facts AS facts_json FROM questions q LEFT JOIN question_details d ON d.question_id=q.id WHERE q.category_id IN (SELECT id FROM categories WHERE id=? OR parent_id=?) AND q.published=1 AND q.lesson IS NOT NULL ORDER BY q.id').all(req.params.category, req.params.category).map(({ facts_json, ...q }) => ({ ...q, facts: JSON.parse(facts_json || '[]') })));
  });
  app.post('/api/quizzes', auth, (req, res) => {
    const input = selection.parse(req.body);
    const questions = pickQuestions(input.category, input.count);
    const id = db.transaction(() => newSession(req.playerId, null, questions))();
    res.status(201).json({ id, expiresAt: getSession(id, req.playerId).expires_at, questions: questions.map(publicQuestion) });
  });
  app.get('/api/quizzes/:id', auth, (req, res) => {
    const session = getSession(req.params.id, req.playerId);
    if (session.room_code) completeRoom(session.room_code);
    res.json({ id: session.id, expiresAt: session.expires_at, questions: sessionQuestions(session.id).map(publicQuestion), answeredQuestionIds: prepare('SELECT question_id FROM answers WHERE session_id=? AND player_id=?').all(session.id, req.playerId).map(a => a.question_id) });
  });
  app.post('/api/quizzes/:id/answers', auth, (req, res) => {
    const input = z.object({ questionId: z.string().max(100), choice: z.number().int().min(0).max(3) }).strict().parse(req.body);
    const session = getSession(req.params.id, req.playerId);
    const question = prepare('SELECT q.* FROM questions q JOIN session_questions sq ON sq.question_id=q.id WHERE sq.session_id=? AND q.id=?').get(session.id, input.questionId);
    if (!question) fail(404, 'Question not in this quiz');
    if (input.choice >= JSON.parse(question.choices).length) fail(400, 'Choose an available answer');
    const result = db.transaction(() => {
      // Recover a response lost in transit, without accepting a changed answer or awarding XP twice.
      const existing = prepare('SELECT choice,correct FROM answers WHERE session_id=? AND question_id=? AND player_id=?').get(session.id, question.id, req.playerId);
      if (existing) {
        if (existing.choice !== input.choice) fail(409, 'This question was already answered with a different choice');
        return { ...answerMetadata(question), correct: Boolean(existing.correct), xpAwarded: 0, replayed: true, correctIndex: question.correct_index, explanation: question.explanation, sourceUrl: question.source_url, facts: factsFor(question.id) };
      }
      if (session.expires_at <= now()) fail(409, 'Quiz has expired');
      if (session.room_code && requireRoom(session.room_code, req.playerId).status !== 'playing') fail(409, 'Game is not running');
      const correct = question.correct_index === input.choice;
      prepare('INSERT INTO answers VALUES (?,?,?,?,?,?)').run(session.id, question.id, req.playerId, input.choice, Number(correct), now());
      const awarded = correct ? prepare('INSERT OR IGNORE INTO mastery VALUES (?,?)').run(req.playerId, question.id).changes * question.xp_reward : 0;
      return { ...answerMetadata(question), correct, xpAwarded: awarded, correctIndex: question.correct_index, explanation: question.explanation, sourceUrl: question.source_url, facts: factsFor(question.id) };
    })();
    if (session.room_code) { broadcast(session.room_code); res.json({ accepted: true }); }
    else res.json(result);
  });
  app.get('/api/quizzes/:id/results', auth, (req, res) => {
    const session = getSession(req.params.id, req.playerId);
    const questions = sessionQuestions(session.id);
    const answers = prepare('SELECT question_id,choice,correct FROM answers WHERE session_id=? AND player_id=?').all(session.id, req.playerId);
    if (session.room_code) {
      completeRoom(session.room_code);
      if (requireRoom(session.room_code, req.playerId).status !== 'completed') fail(409, 'Wait for the game to finish');
    } else if (answers.length !== questions.length && session.expires_at > now()) fail(409, 'Finish the quiz first');
    res.json({ ...roundResult(answers.filter(a => a.correct).length, questions.length), score: answers.filter(a => a.correct).length * 10, total: questions.length, answered: answers.length,
      questions: questions.map(q => ({ ...publicQuestion(q), ...answerMetadata(q), correctIndex: q.correct_index, explanation: q.explanation, sourceUrl: q.source_url, facts: JSON.parse(q.facts_json || '[]'), yourChoice: answers.find(a => a.question_id === q.id)?.choice ?? null })) });
  });
  app.post('/api/rooms', auth, (req, res) => {
    const { category } = selection.omit({ count: true }).parse(req.body);
    pickQuestions(category, 1);
    const code = db.transaction(() => {
      const open = prepare("SELECT COUNT(*) AS n FROM rooms WHERE host_id=? AND status!='completed' AND created_at>?").get(req.playerId, now() - 24 * 3600000).n;
      if (open >= 5) fail(409, 'You already have five active rooms');
      let code;
      do { code = randomBytes(4).toString('hex').toUpperCase(); } while (prepare('SELECT 1 FROM rooms WHERE code=?').get(code));
      prepare('INSERT INTO rooms(code,host_id,category_id,created_at) VALUES (?,?,?,?)').run(code, req.playerId, category ?? null, now());
      prepare('INSERT INTO room_members VALUES (?,?)').run(code, req.playerId);
      return code;
    })();
    res.status(201).json(roomView(code));
  });
  app.post('/api/rooms/:code/join', auth, (req, res) => {
    const code = req.params.code.toUpperCase();
    const room = prepare('SELECT * FROM rooms WHERE code=?').get(code);
    if (!room) fail(404, 'Room not found');
    if (member(code, req.playerId)) return res.json(roomView(code));
    if (room.status !== 'waiting' || room.created_at + 24 * 3600000 <= now()) fail(409, 'Room is closed');
    if (prepare('SELECT COUNT(*) AS n FROM room_members WHERE room_code=?').get(code).n >= 8) fail(409, 'Room is full');
    prepare('INSERT INTO room_members VALUES (?,?)').run(code, req.playerId);
    broadcast(code);
    res.json(roomView(code));
  });
  app.get('/api/rooms/:code', auth, (req, res) => { const code = req.params.code.toUpperCase(); requireRoom(code, req.playerId); res.json(roomView(code)); });
  app.post('/api/rooms/:code/start', auth, (req, res) => {
    const code = req.params.code.toUpperCase();
    const room = requireRoom(code, req.playerId);
    if (room.host_id !== req.playerId) fail(403, 'Only the host can start');
    if (room.status !== 'waiting' || room.created_at + 24 * 3600000 <= now()) fail(409, 'Room is closed');
    if (prepare('SELECT COUNT(*) AS n FROM room_members WHERE room_code=?').get(code).n < 2) fail(409, 'At least two players are needed');
    const { count } = selection.omit({ category: true }).parse(req.body);
    const questions = pickQuestions(room.category_id, count);
    db.transaction(() => { newSession(null, code, questions); prepare("UPDATE rooms SET status='playing' WHERE code=?").run(code); })();
    broadcast(code);
    res.json(roomView(code));
  });

  io.use((socket, next) => {
    try { const payload = verify(socket.handshake.auth?.token); socket.data.playerId = payload.sub; socket.data.expiresAt = payload.exp * 1000; next(); } catch { next(new Error('Sign in required')); }
  });
  io.on('connection', socket => {
    const expiry = setTimeout(() => socket.disconnect(true), Math.max(0, socket.data.expiresAt - Date.now()));
    expiry.unref();
    socket.on('disconnect', () => clearTimeout(expiry));
    let lastWatch = 0;
    socket.on('room:watch', async (input, ack) => {
      if (typeof ack !== 'function') return;
      try {
        if (Date.now() - lastWatch < 200) fail(429, 'Please slow down');
        lastWatch = Date.now();
        const code = z.string().regex(/^[A-Fa-f0-9]{8}$/).parse(input).toUpperCase();
        requireRoom(code, socket.data.playerId);
        if (socket.data.watchedRoom) await socket.leave(socket.data.watchedRoom);
        await socket.join(code);
        socket.data.watchedRoom = code;
        ack({ ok: true, room: roomView(code) });
      } catch { ack({ ok: false, error: 'Room unavailable' }); }
    });
  });
  // Complete timed-out rooms even if a player disconnects without another HTTP request.
  const expiryTimer = setInterval(() => {
    for (const { code } of prepare("SELECT r.code FROM rooms r JOIN sessions s ON s.room_code=r.code WHERE r.status='playing' AND s.expires_at<=?").all(now())) broadcast(code);
  }, 1000);
  expiryTimer.unref();
  app.use((req, res) => res.status(404).json({ error: 'Not found' }));
  app.use((error, req, res, next) => {
    if (error.code === 'SQLITE_BUSY' || error.code === 'SQLITE_LOCKED') {
      res.setHeader('Retry-After', '1');
      return res.status(503).json({ error: 'The quiz server is busy. Please try again shortly.', requestId: req.requestId });
    }
    if (error instanceof z.ZodError) return res.status(400).json({ error: 'Invalid input', details: error.issues.map(i => ({ path: i.path, message: i.message })) });
    const status = error.status ?? 500;
    if (status >= 500) {
      if (production) console.error(JSON.stringify({ event: 'request_failed', requestId: req.requestId, method: req.method, status }));
      else console.error(error);
    }
    res.status(status).json({ error: status >= 500 ? 'Internal server error' : error.message, requestId: req.requestId });
  });
  let closePromise;
  return { app, server, io, close() {
    closePromise ??= (async () => {
      clearInterval(expiryTimer);
      await new Promise(resolve => io.close(resolve));
      db.close();
    })();
    return closePromise;
  } };
}
