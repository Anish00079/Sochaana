-- Additive upgrade: existing accounts, answers and mastery stay intact.
CREATE TABLE IF NOT EXISTS guest_credentials (
  player_id TEXT PRIMARY KEY REFERENCES players(id) ON DELETE CASCADE,
  key_hash TEXT NOT NULL UNIQUE CHECK(length(key_hash) = 64),
  created_at INTEGER NOT NULL
);
PRAGMA user_version = 3;
