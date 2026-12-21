CREATE TABLE IF NOT EXISTS accounts (email TEXT PRIMARY KEY, uid TEXT UNIQUE NOT NULL, created INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS limits (k TEXT PRIMARY KEY, n INTEGER NOT NULL, until INTEGER NOT NULL);
CREATE INDEX IF NOT EXISTS limits_exp ON limits(until);
CREATE TABLE IF NOT EXISTS challenges (email TEXT PRIMARY KEY, id TEXT UNIQUE, proof TEXT, expires INTEGER, tries INTEGER, purpose TEXT, used TEXT, delivery TEXT);
CREATE INDEX IF NOT EXISTS challenge_exp ON challenges(expires);
CREATE TABLE IF NOT EXISTS sessions (sid TEXT PRIMARY KEY, uid TEXT REFERENCES accounts(uid) ON DELETE CASCADE, game TEXT, access TEXT UNIQUE, refresh TEXT UNIQUE, previous TEXT, retry TEXT, retry_until INTEGER, access_exp INTEGER, expires INTEGER);
CREATE INDEX IF NOT EXISTS sessions_uid ON sessions(uid);
CREATE INDEX IF NOT EXISTS sessions_exp ON sessions(expires);
