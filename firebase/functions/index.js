import { readFileSync } from 'node:fs';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { defineBoolean } from 'firebase-functions/params';
import { createService } from './service.js';

initializeApp();
const catalog = JSON.parse(readFileSync(new URL('./catalog.json', import.meta.url), 'utf8'));
const service = createService(getFirestore(), catalog);
const enforceAppCheck = defineBoolean('ENFORCE_APP_CHECK', { default: false });
const callable = method => onCall({ region: 'asia-south1', maxInstances: 5, enforceAppCheck }, async request => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in to play online.');
  return service[method](request.auth.uid, request.data);
});
export const registerPlayer = callable('register');
export const playerProfile = callable('profile');
export const startQuiz = callable('startQuiz');
export const getQuiz = callable('quiz');
export const submitAnswer = callable('answer');
export const quizResults = callable('results');
export const getLeaderboard = callable('leaderboard');
