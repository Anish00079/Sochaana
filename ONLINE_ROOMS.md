# Friends and classroom rooms

The 0.16.1 update below is prepared locally. Its early-advance database migration
and updated website await production deployment approval.

Live at https://sochaanaa.netlify.app/play/ on 28 September 2026.
Open **Home > Friends & classroom**. Android version **0.16.1 (25)** is prepared
in [the signed APK](dist/sochaanaa-supabase.apk). The existing 0.16.0 production deployment is `6aba1a902dcca99118389014`.
Two separate browser accounts completed both modes and rejoined after reload;
temporary verification accounts and rooms were removed.

## Play

1. Connect an online player when prompted (saved anonymous accounts work).
2. To challenge a friend, select **1v1 friend**. To host a lesson, select **Classroom**.
3. Choose a topic from the existing question bank, 1–20 questions and a 15, 30, 45 or 60 second timer.
4. Enter an optional custom code (4–12 letters/numbers), or let the app generate one.
5. Share the code. Other players select **Join room**. The host starts after everyone joins.

A 1v1 has two competing players including its host. A classroom allows up to 50 students plus the teacher. The teacher observes progress and rankings without competing, and can end a classroom quiz early. New players cannot join after the quiz starts. Existing members can rejoin with the same account. The app remembers the last room on that device.

Everyone gets a five-second countdown and the same timed question sequence. Questions advance as soon as every competing player answers, or when the timer expires. In 1v1 this means both players; in a classroom this means all students, excluding the teacher. Each new question gets a fresh timer, and the final answer can finish the quiz early. One correct answer earns one point; wrong or missed answers earn zero. More correct answers ranks first. Ties use the total server-measured time spent on correct answers, with lower time first; exact ties share a rank. Time is measured when the answer reaches the server, so connection latency contributes.

Answers lock after submission. Grades and updated scores appear once everyone has answered or the question timer ends. Each player can review the previous answer; the final board shows correct-answer totals and tie-break times. Room scores do not award global/seasonal leaderboard XP or affect solo quiz statistics.

Codes are case-insensitive and expire after 24 hours. An expired code can be reused; doing so deletes that expired room and its membership/answers. Expiration alone does not delete historical records. Hosts can create up to ten rooms per hour. Leaving a screen keeps the room open; share codes only with intended participants.

## Implementation

- `supabase/migrations/202609280003_rooms.sql`: private room, membership and answer tables, private room view, authenticated `room_api` function.
- Supabase Auth supplies identity; the caller cannot provide a player ID, score, answer time, start time or deadline.
- A room row lock serializes joins, starts and answers. Capacity and host permissions are checked inside the transaction. Identical answer retries are idempotent; changing a saved answer is rejected.
- `supabase/migrations/202609280004_room_early_advance.sql` stores the current question and its start time. A room lock serializes early advances, timer expiry and retries.
- Server time determines the question currently open. Future questions and answer keys are not exposed. Direct table access is denied. A room can be read only by its members.
- Flutter polls playing rooms every second (waiting rooms every two seconds) and renders a local countdown anchored to server time. The final answer response immediately contains the next question or final board; other clients follow on their next poll. Reconnecting refreshes authoritative state. There is no separate WebSocket server or paid scheduler.
- The bundled offline bank remains available to players; these are learning activities, not proctored exams.

## Build and verify

```powershell
npm.cmd run test:supabase-rooms
npm.cmd run test:supabase-leaderboard
npm.cmd run supabase:prepare
.\build-web.ps1 -SupabaseLeaderboard
npm.cmd run build:website
```

`supabase/deploy.ps1` includes room security tests and the room migration. The existing solo leaderboard and weekly/monthly reset behavior are preserved.

Verification covers private access, custom codes, two-player/50-student limits, host-only start/end, countdowns, late/future answers, answer retries, locked choices, ranking ties, teacher exclusion, rejoining, expiration and migration replay. Live checks exercise real server timers, concurrent requests and separate accounts. Flutter tests cover answer locking, teacher controls, expired questions and saved-room rejoining.
