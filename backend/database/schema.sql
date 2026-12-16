-- ============================================================
-- 同频 · 校园社团交友平台 — 数据库结构（WorkBuddy 云 / PostgreSQL）
-- 应用 ID: wbapp_ccA0KBRDGeF6yuwISiwPmb
-- 说明：在云服务控制台的「数据库 → SQL 执行」中按 migrate 模式依次执行。
-- ============================================================

-- ---------- 1. 数据表 ----------
CREATE TABLE IF NOT EXISTS clubs (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  owner_id TEXT NOT NULL DEFAULT auth.uid(),
  owner_name TEXT,
  name TEXT NOT NULL,
  category TEXT NOT NULL DEFAULT '其他',
  description TEXT,
  cover_path TEXT,
  tags TEXT[] DEFAULT '{}',
  member_count INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'active',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS activities (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  owner_id TEXT NOT NULL DEFAULT auth.uid(),
  club_id BIGINT,
  title TEXT NOT NULL,
  description TEXT,
  location TEXT,
  event_time TEXT,
  cover_path TEXT,
  signup_count INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'active',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS profiles (
  id TEXT PRIMARY KEY DEFAULT auth.uid(),
  display_name TEXT,
  avatar_path TEXT,
  bio TEXT,
  school TEXT,
  major TEXT,
  grade TEXT,
  interests TEXT[] DEFAULT '{}',
  gender TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS memberships (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  club_id BIGINT NOT NULL,
  user_id TEXT NOT NULL DEFAULT auth.uid(),
  user_name TEXT,
  status TEXT NOT NULL DEFAULT 'approved',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (club_id, user_id)
);

CREATE TABLE IF NOT EXISTS messages (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  owner_id TEXT NOT NULL DEFAULT auth.uid(),
  owner_name TEXT,
  subject TEXT,
  content TEXT NOT NULL,
  contact TEXT,
  status TEXT NOT NULL DEFAULT 'new',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ---------- 2. 启用行级安全 ----------
ALTER TABLE clubs       ENABLE ROW LEVEL SECURITY;
ALTER TABLE activities  ENABLE ROW LEVEL SECURITY;
ALTER TABLE profiles    ENABLE ROW LEVEL SECURITY;
ALTER TABLE memberships ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages    ENABLE ROW LEVEL SECURITY;

-- ---------- 3. 授权 ----------
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.clubs       TO authenticated, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.activities  TO authenticated, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.profiles    TO authenticated, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.memberships TO authenticated, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.messages    TO authenticated, anon;

-- ---------- 4. RLS 策略 ----------
-- clubs / activities：公开读，拥有者增删改
CREATE POLICY clubs_read_all    ON clubs       FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY clubs_insert_own  ON clubs       FOR INSERT TO authenticated, anon WITH CHECK (owner_id = auth.uid());
CREATE POLICY clubs_update_own  ON clubs       FOR UPDATE TO authenticated, anon USING (owner_id = auth.uid()) WITH CHECK (owner_id = auth.uid());
CREATE POLICY clubs_delete_own  ON clubs       FOR DELETE TO authenticated, anon USING (owner_id = auth.uid());

CREATE POLICY activities_read_all   ON activities FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY activities_insert_own ON activities FOR INSERT TO authenticated, anon WITH CHECK (owner_id = auth.uid());
CREATE POLICY activities_update_own ON activities FOR UPDATE TO authenticated, anon USING (owner_id = auth.uid()) WITH CHECK (owner_id = auth.uid());
CREATE POLICY activities_delete_own ON activities FOR DELETE TO authenticated, anon USING (owner_id = auth.uid());

-- profiles：仅本人可读写
CREATE POLICY profiles_select_own ON profiles FOR SELECT TO authenticated, anon USING (id = auth.uid());
CREATE POLICY profiles_insert_own ON profiles FOR INSERT TO authenticated, anon WITH CHECK (id = auth.uid());
CREATE POLICY profiles_update_own ON profiles FOR UPDATE TO authenticated, anon USING (id = auth.uid()) WITH CHECK (id = auth.uid());
CREATE POLICY profiles_delete_own ON profiles FOR DELETE TO authenticated, anon USING (id = auth.uid());

-- memberships：公开读，本人增删
CREATE POLICY memberships_read_all   ON memberships FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY memberships_insert_own ON memberships FOR INSERT TO authenticated, anon WITH CHECK (user_id = auth.uid());
CREATE POLICY memberships_delete_own ON memberships FOR DELETE TO authenticated, anon USING (user_id = auth.uid());

-- messages：公开读，本人增/删
CREATE POLICY messages_read_all   ON messages FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY messages_insert_own ON messages FOR INSERT TO authenticated, anon WITH CHECK (owner_id = auth.uid());
CREATE POLICY messages_delete_own ON messages FOR DELETE TO authenticated, anon USING (owner_id = auth.uid());
