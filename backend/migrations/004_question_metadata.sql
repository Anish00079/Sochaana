-- Applied once, transactionally, using schema_migrations in db.js.
ALTER TABLE questions ADD COLUMN interesting_fact TEXT;
ALTER TABLE questions ADD COLUMN year_date TEXT;
ALTER TABLE questions ADD COLUMN related_person TEXT;
ALTER TABLE questions ADD COLUMN related_place TEXT;
ALTER TABLE questions ADD COLUMN hint TEXT;
-- Published bank questions retain the existing ten-XP mastery rule.
ALTER TABLE questions ADD COLUMN xp_reward INTEGER NOT NULL DEFAULT 10 CHECK(xp_reward = 10);
PRAGMA user_version = 4;
