CREATE TABLE IF NOT EXISTS study_plans (
  id SERIAL PRIMARY KEY,
  owner VARCHAR(100) NOT NULL,
  plan_name VARCHAR(255) NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS tasks (
  id SERIAL PRIMARY KEY,
  plan_id INTEGER REFERENCES study_plans(id) ON DELETE SET NULL,
  owner VARCHAR(100) NOT NULL,
  plan_name VARCHAR(255),
  title VARCHAR(255) NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  week INTEGER NOT NULL CHECK (week >= 1),
  category VARCHAR(100) NOT NULL,
  status VARCHAR(32) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'in_progress', 'completed')),
  due_date DATE NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_tasks_owner ON tasks(owner);
CREATE INDEX IF NOT EXISTS idx_tasks_week ON tasks(week);
CREATE INDEX IF NOT EXISTS idx_tasks_status ON tasks(status);
