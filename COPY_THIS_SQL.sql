-- ============================================================
-- COPY AND PASTE THIS ENTIRE SCRIPT INTO SUPABASE SQL EDITOR
-- Then click "Run" (or press CTRL+J)
-- ============================================================

-- ============================================================
-- 1. USERS TABLE
-- ============================================================
CREATE TABLE IF NOT EXISTS public.users (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  role TEXT NOT NULL CHECK (role IN ('user', 'response_team')),
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own profile"
  ON public.users
  FOR SELECT
  USING (auth.uid() = id);

CREATE POLICY "Users can update own profile"
  ON public.users
  FOR UPDATE
  USING (auth.uid() = id);

CREATE POLICY "Users can insert own profile"
  ON public.users
  FOR INSERT
  WITH CHECK (auth.uid() = id);

-- ============================================================
-- 2. EMERGENCIES TABLE
-- ============================================================
CREATE TABLE IF NOT EXISTS public.emergencies (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  emergency_type TEXT NOT NULL,
  priority TEXT NOT NULL DEFAULT 'Medium' CHECK (priority IN ('High', 'Medium', 'Low')),
  description TEXT,
  latitude DOUBLE PRECISION NOT NULL,
  longitude DOUBLE PRECISION NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'on_the_way', 'resolved', 'cancelled')),
  response_team_id UUID REFERENCES public.users(id) ON DELETE SET NULL,
  eta_minutes INTEGER,
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_emergencies_user_id ON public.emergencies(user_id);
CREATE INDEX IF NOT EXISTS idx_emergencies_status ON public.emergencies(status);
CREATE INDEX IF NOT EXISTS idx_emergencies_created_at ON public.emergencies(created_at DESC);

ALTER TABLE public.emergencies ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own emergencies"
  ON public.emergencies
  FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Response teams can view all emergencies"
  ON public.emergencies
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE users.id = auth.uid()
      AND users.role = 'response_team'
    )
  );

CREATE POLICY "Users can create own emergencies"
  ON public.emergencies
  FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own emergencies"
  ON public.emergencies
  FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Response teams can update emergencies"
  ON public.emergencies
  FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE users.id = auth.uid()
      AND users.role = 'response_team'
    )
  );

-- ============================================================
-- 3. EMERGENCY_MESSAGES TABLE
-- ============================================================
CREATE TABLE IF NOT EXISTS public.emergency_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  emergency_id UUID NOT NULL REFERENCES public.emergencies(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  sender_role TEXT NOT NULL CHECK (sender_role IN ('user', 'response_team')),
  message TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_emergency_messages_emergency_id ON public.emergency_messages(emergency_id);
CREATE INDEX IF NOT EXISTS idx_emergency_messages_created_at ON public.emergency_messages(created_at DESC);

ALTER TABLE public.emergency_messages ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own emergency messages"
  ON public.emergency_messages
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.emergencies
      WHERE emergencies.id = emergency_messages.emergency_id
      AND emergencies.user_id = auth.uid()
    )
  );

CREATE POLICY "Response teams can view all emergency messages"
  ON public.emergency_messages
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE users.id = auth.uid()
      AND users.role = 'response_team'
    )
  );

CREATE POLICY "Users can create messages for own emergencies"
  ON public.emergency_messages
  FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.emergencies
      WHERE emergencies.id = emergency_messages.emergency_id
      AND emergencies.user_id = auth.uid()
    )
    AND auth.uid() = sender_id
  );

CREATE POLICY "Response teams can create messages"
  ON public.emergency_messages
  FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE users.id = auth.uid()
      AND users.role = 'response_team'
    )
    AND auth.uid() = sender_id
  );

-- ============================================================
-- 4. FUNCTIONS & TRIGGERS
-- ============================================================
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_users_updated_at
  BEFORE UPDATE ON public.users
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_emergencies_updated_at
  BEFORE UPDATE ON public.emergencies
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- 5. AUTO-CREATE USER PROFILE ON SIGNUP
-- ============================================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.users (id, email, name, role)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'name', 'User'),
    COALESCE(NEW.raw_user_meta_data->>'role', 'user')
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- ============================================================
-- ✅ DONE! All tables created successfully.
-- ============================================================





