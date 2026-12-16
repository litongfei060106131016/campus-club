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

-- 社团讨论区帖子（仅社团成员可发帖，所有人可读）
CREATE TABLE IF NOT EXISTS club_posts (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  club_id BIGINT NOT NULL,
  owner_id TEXT NOT NULL DEFAULT auth.uid(),
  owner_name TEXT,
  content TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 私信会话（双方各存昵称，仅参与者可见）
CREATE TABLE IF NOT EXISTS conversations (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_a TEXT NOT NULL,
  user_b TEXT NOT NULL,
  user_a_name TEXT,
  user_b_name TEXT,
  club_id BIGINT,
  last_message TEXT,
  last_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (user_a, user_b)
);

-- 私信消息（仅会话双方可见）
CREATE TABLE IF NOT EXISTS direct_messages (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  conversation_id BIGINT NOT NULL,
  sender_id TEXT NOT NULL DEFAULT auth.uid(),
  sender_name TEXT,
  content TEXT NOT NULL,
  read_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ---------- 2. 启用行级安全 ----------
ALTER TABLE clubs            ENABLE ROW LEVEL SECURITY;
ALTER TABLE activities       ENABLE ROW LEVEL SECURITY;
ALTER TABLE profiles         ENABLE ROW LEVEL SECURITY;
ALTER TABLE memberships      ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages         ENABLE ROW LEVEL SECURITY;
ALTER TABLE club_posts       ENABLE ROW LEVEL SECURITY;
ALTER TABLE conversations    ENABLE ROW LEVEL SECURITY;
ALTER TABLE direct_messages  ENABLE ROW LEVEL SECURITY;

-- ---------- 3. 授权 ----------
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.clubs           TO authenticated, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.activities      TO authenticated, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.profiles        TO authenticated, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.memberships     TO authenticated, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.messages        TO authenticated, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.club_posts      TO authenticated, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.conversations   TO authenticated, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.direct_messages TO authenticated, anon;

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

-- club_posts：公开读；仅社团成员可发帖；本人可删
CREATE POLICY club_posts_read_all ON club_posts FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY club_posts_insert_member ON club_posts FOR INSERT TO authenticated, anon
  WITH CHECK (owner_id = auth.uid() AND EXISTS (SELECT 1 FROM memberships m WHERE m.club_id = club_posts.club_id AND m.user_id = auth.uid()));
CREATE POLICY club_posts_delete_own ON club_posts FOR DELETE TO authenticated, anon USING (owner_id = auth.uid());

-- conversations：仅会话双方可见 / 可建 / 可更新摘要
CREATE POLICY conversations_read_own   ON conversations FOR SELECT TO authenticated, anon USING (user_a = auth.uid() OR user_b = auth.uid());
CREATE POLICY conversations_insert_own ON conversations FOR INSERT TO authenticated, anon WITH CHECK (user_a = auth.uid() OR user_b = auth.uid());
CREATE POLICY conversations_update_own ON conversations FOR UPDATE TO authenticated, anon
  USING (user_a = auth.uid() OR user_b = auth.uid()) WITH CHECK (user_a = auth.uid() OR user_b = auth.uid());

-- direct_messages：仅会话双方可读/更新；发送者须为参与者且本人
CREATE POLICY dm_read_participant ON direct_messages FOR SELECT TO authenticated, anon
  USING (EXISTS (SELECT 1 FROM conversations c WHERE c.id = conversation_id AND (c.user_a = auth.uid() OR c.user_b = auth.uid())));
CREATE POLICY dm_insert_sender ON direct_messages FOR INSERT TO authenticated, anon
  WITH CHECK (sender_id = auth.uid() AND EXISTS (SELECT 1 FROM conversations c WHERE c.id = conversation_id AND (c.user_a = auth.uid() OR c.user_b = auth.uid())));
CREATE POLICY dm_update_receiver ON direct_messages FOR UPDATE TO authenticated, anon
  USING (EXISTS (SELECT 1 FROM conversations c WHERE c.id = conversation_id AND (c.user_a = auth.uid() OR c.user_b = auth.uid())))
  WITH CHECK (EXISTS (SELECT 1 FROM conversations c WHERE c.id = conversation_id AND (c.user_a = auth.uid() OR c.user_b = auth.uid())));
