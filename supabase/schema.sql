-- ============================================================
-- MODULE 2: Supabase Database Schema
-- Disaster SOS App - Backend Tables & Security Policies
-- ============================================================
-- 
-- SETUP INSTRUCTIONS:
-- 1. Go to your Supabase project dashboard
-- 2. Navigate to SQL Editor
-- 3. Copy and paste this entire file
-- 4. Click "Run" to execute
-- 
-- This will create:
-- - users table (extends Supabase auth.users)
-- - emergencies table
-- - emergency_tickets table (for chat-based emergency reporting)
-- - emergency_messages table (optional, for chat)
-- - Row Level Security (RLS) policies
-- ============================================================

-- ============================================================
-- 1. USERS TABLE
-- ============================================================
-- Extends Supabase auth.users with additional profile data
-- Role: 'user' or 'response_team'

CREATE TABLE IF NOT EXISTS public.users (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  role TEXT NOT NULL CHECK (role IN ('user', 'response_team')),
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Enable Row Level Security
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

-- RLS Policy: Users can read their own profile
CREATE POLICY "Users can view own profile"
  ON public.users
  FOR SELECT
  USING (auth.uid() = id);

-- RLS Policy: Users can update their own profile
CREATE POLICY "Users can update own profile"
  ON public.users
  FOR UPDATE
  USING (auth.uid() = id);

-- RLS Policy: Response teams can view all user profiles (to see who created emergencies)
CREATE POLICY "Response teams can view all profiles"
  ON public.users
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE users.id = auth.uid()
      AND users.role = 'response_team'
    )
  );

-- RLS Policy: Anyone can insert (signup handled by Supabase Auth)
CREATE POLICY "Users can insert own profile"
  ON public.users
  FOR INSERT
  WITH CHECK (auth.uid() = id);

-- ============================================================
-- 2. EMERGENCIES TABLE
-- ============================================================
-- Stores all emergency requests with status tracking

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

-- Create index for faster queries
CREATE INDEX IF NOT EXISTS idx_emergencies_user_id ON public.emergencies(user_id);
CREATE INDEX IF NOT EXISTS idx_emergencies_status ON public.emergencies(status);
CREATE INDEX IF NOT EXISTS idx_emergencies_created_at ON public.emergencies(created_at DESC);

-- Enable Row Level Security
ALTER TABLE public.emergencies ENABLE ROW LEVEL SECURITY;

-- RLS Policy: Users can view their own emergencies
CREATE POLICY "Users can view own emergencies"
  ON public.emergencies
  FOR SELECT
  USING (auth.uid() = user_id);

-- RLS Policy: Response teams can view all emergencies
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

-- RLS Policy: Users can insert their own emergencies
-- Note: This requires the user to be authenticated (email confirmed if email confirmation is enabled)
CREATE POLICY "Users can create own emergencies"
  ON public.emergencies
  FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- RLS Policy: Users can update their own emergencies (for cancellation)
CREATE POLICY "Users can update own emergencies"
  ON public.emergencies
  FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- RLS Policy: Response teams can update any emergency status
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
-- 3. EMERGENCY_TICKETS TABLE
-- ============================================================
-- Stores emergency tickets for chat-based emergency reporting
-- Each user can only have one active ticket at a time

CREATE TABLE IF NOT EXISTS public.emergency_tickets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_id TEXT NOT NULL UNIQUE,
  user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  status TEXT NOT NULL DEFAULT 'waiting_for_response' CHECK (status IN ('waiting_for_response', 'responder_connected', 'resolved', 'cancelled')),
  emergency_type TEXT,
  latitude DOUBLE PRECISION,
  longitude DOUBLE PRECISION,
  chat_messages JSONB NOT NULL DEFAULT '[]'::jsonb,
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  resolved_at TIMESTAMPTZ
);

-- Create index for faster queries
CREATE INDEX IF NOT EXISTS idx_emergency_tickets_user_id ON public.emergency_tickets(user_id);
CREATE INDEX IF NOT EXISTS idx_emergency_tickets_ticket_id ON public.emergency_tickets(ticket_id);
CREATE INDEX IF NOT EXISTS idx_emergency_tickets_status ON public.emergency_tickets(status);
CREATE INDEX IF NOT EXISTS idx_emergency_tickets_created_at ON public.emergency_tickets(created_at DESC);

-- Enable Row Level Security
ALTER TABLE public.emergency_tickets ENABLE ROW LEVEL SECURITY;

-- RLS Policy: Users can view their own tickets
CREATE POLICY "Users can view own tickets"
  ON public.emergency_tickets
  FOR SELECT
  USING (auth.uid() = user_id);

-- RLS Policy: Response teams can view all tickets
CREATE POLICY "Response teams can view all tickets"
  ON public.emergency_tickets
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE users.id = auth.uid()
      AND users.role = 'response_team'
    )
  );

-- RLS Policy: Users can insert their own tickets
CREATE POLICY "Users can create own tickets"
  ON public.emergency_tickets
  FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- RLS Policy: Users can update their own tickets
CREATE POLICY "Users can update own tickets"
  ON public.emergency_tickets
  FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- RLS Policy: Response teams can update any ticket status
CREATE POLICY "Response teams can update tickets"
  ON public.emergency_tickets
  FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE users.id = auth.uid()
      AND users.role = 'response_team'
    )
  );

-- RLS Policy: Users can delete their own resolved/cancelled tickets
CREATE POLICY "Users can delete own resolved tickets"
  ON public.emergency_tickets
  FOR DELETE
  USING (
    auth.uid() = user_id
    AND (status = 'resolved' OR status = 'cancelled')
  );

-- Trigger for updated_at timestamp
DROP TRIGGER IF EXISTS update_emergency_tickets_updated_at ON public.emergency_tickets;
CREATE TRIGGER update_emergency_tickets_updated_at
  BEFORE UPDATE ON public.emergency_tickets
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- 4. EMERGENCY_MESSAGES TABLE (Optional - for chat)
-- ============================================================
-- Stores chat messages between users and response teams

CREATE TABLE IF NOT EXISTS public.emergency_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  emergency_id UUID NOT NULL REFERENCES public.emergencies(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  sender_role TEXT NOT NULL CHECK (sender_role IN ('user', 'response_team')),
  message TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Create index for faster queries
CREATE INDEX IF NOT EXISTS idx_emergency_messages_emergency_id ON public.emergency_messages(emergency_id);
CREATE INDEX IF NOT EXISTS idx_emergency_messages_created_at ON public.emergency_messages(created_at DESC);

-- Enable Row Level Security
ALTER TABLE public.emergency_messages ENABLE ROW LEVEL SECURITY;

-- RLS Policy: Users can view messages for their own emergencies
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

-- RLS Policy: Response teams can view messages for all emergencies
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

-- RLS Policy: Users can insert messages for their own emergencies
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

-- RLS Policy: Response teams can insert messages for any emergency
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
-- 5. FUNCTIONS & TRIGGERS
-- ============================================================

-- Function to automatically update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger for users table
DROP TRIGGER IF EXISTS update_users_updated_at ON public.users;
CREATE TRIGGER update_users_updated_at
  BEFORE UPDATE ON public.users
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- Trigger for emergencies table
DROP TRIGGER IF EXISTS update_emergencies_updated_at ON public.emergencies;
CREATE TRIGGER update_emergencies_updated_at
  BEFORE UPDATE ON public.emergencies
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- 6. FUNCTION: Auto-create user profile on signup
-- ============================================================
-- This function automatically creates a profile in public.users
-- when a new user signs up via Supabase Auth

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

-- Trigger to call function on new user signup
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- ============================================================
-- SETUP COMPLETE!
-- ============================================================
-- 
-- Next steps:
-- 1. Test the schema by creating a user via Supabase Auth
-- 2. Verify the user profile is created in public.users
-- 3. Test RLS policies by querying as different users
-- 
-- To test RLS policies:
-- - Create a test user via your app
-- - Try to query emergencies as that user
-- - Verify they can only see their own emergencies
-- - Create a response_team user and verify they can see all
-- ============================================================





