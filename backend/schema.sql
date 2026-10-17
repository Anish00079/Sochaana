-- Add future schema changes as versioned migrations. This is the initial schema.
CREATE TABLE IF NOT EXISTS players (
  id TEXT PRIMARY KEY,
  email TEXT NOT NULL UNIQUE COLLATE NOCASE,
  password_hash TEXT NOT NULL,
  display_name TEXT NOT NULL,
  country TEXT NOT NULL DEFAULT 'NP' CHECK(country = 'NP'),
  province TEXT NOT NULL CHECK(province IN ('Koshi','Madhesh','Bagmati','Gandaki','Lumbini','Karnali','Sudurpashchim')),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS categories (
  id TEXT PRIMARY KEY, parent_id TEXT REFERENCES categories(id),
  name TEXT NOT NULL, description TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS questions (
  id TEXT PRIMARY KEY, category_id TEXT NOT NULL REFERENCES categories(id),
  language TEXT NOT NULL DEFAULT 'en', difficulty INTEGER NOT NULL DEFAULT 1 CHECK(difficulty BETWEEN 1 AND 5),
  prompt TEXT NOT NULL, choices TEXT NOT NULL,
  correct_index INTEGER NOT NULL CHECK(correct_index BETWEEN 0 AND 3),
  explanation TEXT NOT NULL, source_url TEXT NOT NULL,
  image_url TEXT, image_alt TEXT, image_credit TEXT, lesson TEXT,
  knowledge_type TEXT NOT NULL DEFAULT 'history' CHECK(knowledge_type IN ('history','geography','tradition','belief','science')),
  published INTEGER NOT NULL DEFAULT 1 CHECK(published IN (0,1))
);
CREATE TABLE IF NOT EXISTS rooms (
  code TEXT PRIMARY KEY, host_id TEXT NOT NULL REFERENCES players(id),
  category_id TEXT REFERENCES categories(id),
  status TEXT NOT NULL DEFAULT 'waiting' CHECK(status IN ('waiting','playing','completed')),
  created_at INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS room_members (
  room_code TEXT NOT NULL REFERENCES rooms(code), player_id TEXT NOT NULL REFERENCES players(id),
  PRIMARY KEY(room_code,player_id)
);
CREATE TABLE IF NOT EXISTS sessions (
  id TEXT PRIMARY KEY, player_id TEXT REFERENCES players(id), room_code TEXT UNIQUE REFERENCES rooms(code),
  expires_at INTEGER NOT NULL,
  CHECK((player_id IS NOT NULL AND room_code IS NULL) OR (player_id IS NULL AND room_code IS NOT NULL))
);
CREATE TABLE IF NOT EXISTS session_questions (
  session_id TEXT NOT NULL REFERENCES sessions(id), question_id TEXT NOT NULL REFERENCES questions(id),
  position INTEGER NOT NULL, PRIMARY KEY(session_id,question_id), UNIQUE(session_id,position)
);
CREATE TABLE IF NOT EXISTS answers (
  session_id TEXT NOT NULL, question_id TEXT NOT NULL, player_id TEXT NOT NULL REFERENCES players(id),
  choice INTEGER NOT NULL CHECK(choice BETWEEN 0 AND 3), correct INTEGER NOT NULL CHECK(correct IN (0,1)),
  created_at INTEGER NOT NULL,
  PRIMARY KEY(session_id,question_id,player_id),
  FOREIGN KEY(session_id,question_id) REFERENCES session_questions(session_id,question_id)
);
CREATE TABLE IF NOT EXISTS mastery (
  player_id TEXT NOT NULL REFERENCES players(id), question_id TEXT NOT NULL REFERENCES questions(id),
  PRIMARY KEY(player_id,question_id)
);
CREATE INDEX IF NOT EXISTS players_region ON players(country,province);
CREATE INDEX IF NOT EXISTS questions_category ON questions(category_id,published);
CREATE INDEX IF NOT EXISTS answers_session_player ON answers(session_id,player_id);
CREATE INDEX IF NOT EXISTS categories_parent ON categories(parent_id);
CREATE INDEX IF NOT EXISTS rooms_host_created ON rooms(host_id,created_at);
CREATE INDEX IF NOT EXISTS rooms_status ON rooms(status);
CREATE TABLE IF NOT EXISTS question_details (
  question_id TEXT PRIMARY KEY REFERENCES questions(id),
  facts TEXT NOT NULL DEFAULT '[]'
);
PRAGMA user_version = 2;
