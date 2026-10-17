import { isAbsolute, resolve } from 'node:path';

export function originUrl(value, name, production = false) {
  let url;
  try { url = new URL(value); } catch { throw new Error(`${name} must be a complete HTTP(S) origin.`); }
  if (!['http:', 'https:'].includes(url.protocol) || url.username || url.password || url.search || url.hash || url.pathname !== '/') {
    throw new Error(`${name} must be an HTTP(S) origin without credentials, a path, query, or fragment.`);
  }
  if (production && url.protocol !== 'https:') throw new Error(`${name} must use HTTPS in production.`);
  return url.origin;
}

function integer(value, fallback, name, min, max) {
  const text = String(value ?? fallback);
  if (!/^\d+$/.test(text) || Number(text) < min || Number(text) > max) throw new Error(`${name} must be an integer from ${min} to ${max}.`);
  return Number(text);
}

export function loadConfig(env = process.env) {
  const production = env.NODE_ENV === 'production';
  const secret = env.JWT_SECRET;
  if (!secret || secret.length < 32 || secret.startsWith('replace-')) throw new Error('Set JWT_SECRET to a random secret of at least 32 characters (npm run setup for local development).');
  if (production && (!env.DATABASE_PATH || !isAbsolute(env.DATABASE_PATH))) {
    throw new Error('Production DATABASE_PATH must be an absolute path on a persistent disk.');
  }
  const publicValue = env.PUBLIC_BASE_URL || env.RENDER_EXTERNAL_URL;
  const publicUrl = publicValue ? originUrl(publicValue, 'PUBLIC_BASE_URL', production) : null;
  const origins = (env.CORS_ORIGINS || (production ? '' : 'http://localhost:5173,http://127.0.0.1:5173'))
    .split(',').map(s => s.trim()).filter(Boolean).map(s => originUrl(s, 'CORS_ORIGINS', production));
  if (publicUrl) origins.push(publicUrl);
  return {
    secret, production, publicUrl, origins: [...new Set(origins)],
    databasePath: resolve(env.DATABASE_PATH || 'backend/data/nepal-quiz.sqlite'),
    host: env.HOST || (production ? '0.0.0.0' : '127.0.0.1'),
    port: integer(env.PORT, 3000, 'PORT', 1, 65535),
    // Never trust arbitrary client-supplied forwarding headers by default.
    trustProxy: integer(env.TRUST_PROXY_HOPS, 0, 'TRUST_PROXY_HOPS', 0, 5),
    backupDirectory: env.BACKUP_DIR ? resolve(env.BACKUP_DIR) : null,
    backupIntervalHours: integer(env.BACKUP_INTERVAL_HOURS, 24, 'BACKUP_INTERVAL_HOURS', 1, 168),
    backupRetention: integer(env.BACKUP_RETENTION, 7, 'BACKUP_RETENTION', 1, 100),
  };
}
