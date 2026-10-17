// Nepal uses UTC+05:45 year-round. Weeks start on Monday at local midnight.
const NEPAL_OFFSET = 345 * 60_000;
export function leaderboardPeriod(period, now) {
  const local = new Date(now + NEPAL_OFFSET);
  const year = local.getUTCFullYear(), month = local.getUTCMonth();
  const midnight = Date.UTC(year, month, local.getUTCDate());
  const start = period === 'monthly'
    ? Date.UTC(year, month, 1)
    : midnight - ((local.getUTCDay() + 6) % 7) * 86_400_000;
  const end = period === 'monthly' ? Date.UTC(year, month + 1, 1) : start + 7 * 86_400_000;
  return { startsAt: start - NEPAL_OFFSET, resetsAt: end - NEPAL_OFFSET };
}

export function seasonalLeaderboard(db, { period, province, limit, playerId, now }) {
  const { startsAt, resetsAt } = leaderboardPeriod(period, now);
  // The first correct server-graded answer is the moment mastery XP was earned.
  // Taking MIN before filtering the period prevents replays earning seasonal XP.
  const ranking = `WITH earned AS (
    SELECT a.player_id, a.question_id, MIN(a.created_at) AS earned_at
    FROM answers a JOIN mastery m ON m.player_id=a.player_id AND m.question_id=a.question_id
    WHERE a.correct=1 GROUP BY a.player_id,a.question_id
  ), totals AS (
    SELECT p.id,p.display_name AS displayName,p.province,COUNT(e.question_id)*10 AS xp
    FROM players p JOIN earned e ON e.player_id=p.id
    WHERE p.country='NP' AND (? IS NULL OR p.province=?)
      AND e.earned_at>=? AND e.earned_at<? AND e.earned_at<=?
    GROUP BY p.id
  ), ranked AS (
    SELECT *,RANK() OVER (ORDER BY xp DESC) AS rank FROM totals
  )`;
  const params = [province ?? null, province ?? null, startsAt, resetsAt, now];
  // One read transaction keeps the list, current player and total consistent.
  return db.transaction(() => {
    const entries = db.prepare(`${ranking} SELECT * FROM ranked ORDER BY xp DESC,displayName,id LIMIT ?`).all(...params, limit);
    const totalPlayers = db.prepare(`${ranking} SELECT COUNT(*) AS total FROM ranked`).get(...params).total;
    let me = playerId ? db.prepare(`${ranking} SELECT * FROM ranked WHERE id=?`).get(...params, playerId) : null;
    if (playerId && !me) {
      const player = db.prepare('SELECT id,display_name AS displayName,province FROM players WHERE id=?').get(playerId);
      if (player) {
        const outsideProvince = province != null && player.province !== province;
        const overall = outsideProvince
          ? db.prepare(`${ranking} SELECT xp FROM ranked WHERE id=?`).get(null, null, startsAt, resetsAt, now, playerId)
          : null;
        me = { ...player, xp: overall?.xp ?? 0, rank: null, outsideProvince };
      }
    }
    return { period, province: province ?? null, startsAt, resetsAt, serverNow: now, timezone: 'Asia/Kathmandu', entries, totalPlayers, me: me ?? null };
  })();
}
