const String createAttacksTable = '''
CREATE TABLE attacks (
  id TEXT PRIMARY KEY,
  start_time INTEGER NOT NULL,
  end_time INTEGER,
  intensity INTEGER NOT NULL CHECK (intensity BETWEEN 1 AND 10),
  symptoms TEXT,
  triggers TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);
''';
