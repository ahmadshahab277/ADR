# SQL Database Setup - Quick Reference Table

## 📊 Database Tables Overview

| Table Name | Purpose | Key Fields |
|------------|---------|------------|
| `users` | User profiles (extends Supabase auth) | id, name, email, role |
| `emergencies` | Emergency requests | id, user_id, emergency_type, status |
| `emergency_messages` | Chat messages (optional) | id, emergency_id, sender_id, message |

---

## 🗂️ Table 1: USERS

### Structure
```sql
CREATE TABLE IF NOT EXISTS public.users (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  role TEXT NOT NULL CHECK (role IN ('user', 'response_team')),
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);
```

### Columns Table

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `id` | UUID | PRIMARY KEY, REFERENCES auth.users | User ID from Supabase Auth |
| `name` | TEXT | NOT NULL | User's full name |
| `email` | TEXT | NOT NULL, UNIQUE | User's email address |
| `role` | TEXT | NOT NULL, CHECK | Either 'user' or 'response_team' |
| `created_at` | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Account creation timestamp |
| `updated_at` | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Last update timestamp |

### RLS Policies

| Policy Name | Operation | Rule |
|------------|----------|------|
| Users can view own profile | SELECT | `auth.uid() = id` |
| Users can update own profile | UPDATE | `auth.uid() = id` |
| Users can insert own profile | INSERT | `auth.uid() = id` |

---

## 🗂️ Table 2: EMERGENCIES

### Structure
```sql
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
```

### Columns Table

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Unique emergency ID |
| `user_id` | UUID | NOT NULL, REFERENCES users | User who created the emergency |
| `emergency_type` | TEXT | NOT NULL | Type: Fire, Medical, Crime, Flood, etc. |
| `priority` | TEXT | NOT NULL, DEFAULT 'Medium', CHECK | 'High', 'Medium', or 'Low' |
| `description` | TEXT | NULL | Additional details about emergency |
| `latitude` | DOUBLE PRECISION | NOT NULL | GPS latitude coordinate |
| `longitude` | DOUBLE PRECISION | NOT NULL | GPS longitude coordinate |
| `status` | TEXT | NOT NULL, DEFAULT 'pending', CHECK | Status: pending, accepted, on_the_way, resolved, cancelled |
| `response_team_id` | UUID | NULL, REFERENCES users | Response team member handling this |
| `eta_minutes` | INTEGER | NULL | Estimated arrival time in minutes |
| `created_at` | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Emergency creation timestamp |
| `updated_at` | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Last update timestamp |

### Indexes

| Index Name | Column(s) | Purpose |
|------------|-----------|---------|
| `idx_emergencies_user_id` | `user_id` | Fast lookup of user's emergencies |
| `idx_emergencies_status` | `status` | Fast filtering by status |
| `idx_emergencies_created_at` | `created_at DESC` | Fast sorting by newest first |

### RLS Policies

| Policy Name | Operation | Rule |
|------------|----------|------|
| Users can view own emergencies | SELECT | `auth.uid() = user_id` |
| Response teams can view all emergencies | SELECT | User role = 'response_team' |
| Users can create own emergencies | INSERT | `auth.uid() = user_id` |
| Users can update own emergencies | UPDATE | `auth.uid() = user_id` |
| Response teams can update emergencies | UPDATE | User role = 'response_team' |

### Status Values

| Status | Description | Who Can Set |
|--------|-------------|-------------|
| `pending` | Emergency created, waiting for response | System (default) |
| `accepted` | Response team accepted the emergency | Response Team |
| `on_the_way` | Response team is en route | Response Team |
| `resolved` | Emergency has been resolved | Response Team |
| `cancelled` | User cancelled the emergency | User |

---

## 🗂️ Table 3: EMERGENCY_MESSAGES (Optional)

### Structure
```sql
CREATE TABLE IF NOT EXISTS public.emergency_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  emergency_id UUID NOT NULL REFERENCES public.emergencies(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  sender_role TEXT NOT NULL CHECK (sender_role IN ('user', 'response_team')),
  message TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);
```

### Columns Table

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Unique message ID |
| `emergency_id` | UUID | NOT NULL, REFERENCES emergencies | Emergency this message belongs to |
| `sender_id` | UUID | NOT NULL, REFERENCES users | User who sent the message |
| `sender_role` | TEXT | NOT NULL, CHECK | 'user' or 'response_team' |
| `message` | TEXT | NOT NULL | Message content |
| `created_at` | TIMESTAMPTZ | NOT NULL, DEFAULT NOW() | Message timestamp |

### Indexes

| Index Name | Column(s) | Purpose |
|------------|-----------|---------|
| `idx_emergency_messages_emergency_id` | `emergency_id` | Fast lookup of messages for an emergency |
| `idx_emergency_messages_created_at` | `created_at DESC` | Fast sorting by newest first |

### RLS Policies

| Policy Name | Operation | Rule |
|------------|----------|------|
| Users can view own emergency messages | SELECT | Emergency belongs to user |
| Response teams can view all messages | SELECT | User role = 'response_team' |
| Users can create messages for own emergencies | INSERT | Emergency belongs to user AND sender is user |
| Response teams can create messages | INSERT | User role = 'response_team' AND sender is user |

---

## 🔧 Functions & Triggers

### Function: Auto-update `updated_at` timestamp

```sql
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;
```

### Triggers Table

| Trigger Name | Table | Event | Function |
|--------------|-------|-------|----------|
| `update_users_updated_at` | `users` | BEFORE UPDATE | `update_updated_at_column()` |
| `update_emergencies_updated_at` | `emergencies` | BEFORE UPDATE | `update_updated_at_column()` |

### Function: Auto-create user profile on signup

```sql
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
```

### Trigger: Auto-create profile

| Trigger Name | Table | Event | Function |
|--------------|-------|-------|----------|
| `on_auth_user_created` | `auth.users` | AFTER INSERT | `handle_new_user()` |

---

## 📋 Complete SQL Setup Script

### Step-by-Step Execution Order

| Step | Action | SQL Command |
|------|--------|-------------|
| 1 | Create users table | Run `CREATE TABLE users...` |
| 2 | Enable RLS on users | `ALTER TABLE users ENABLE ROW LEVEL SECURITY;` |
| 3 | Create users policies | Run all `CREATE POLICY` for users |
| 4 | Create emergencies table | Run `CREATE TABLE emergencies...` |
| 5 | Create emergencies indexes | Run all `CREATE INDEX` for emergencies |
| 6 | Enable RLS on emergencies | `ALTER TABLE emergencies ENABLE ROW LEVEL SECURITY;` |
| 7 | Create emergencies policies | Run all `CREATE POLICY` for emergencies |
| 8 | Create emergency_messages table | Run `CREATE TABLE emergency_messages...` |
| 9 | Create messages indexes | Run all `CREATE INDEX` for messages |
| 10 | Enable RLS on messages | `ALTER TABLE emergency_messages ENABLE ROW LEVEL SECURITY;` |
| 11 | Create messages policies | Run all `CREATE POLICY` for messages |
| 12 | Create update function | Run `CREATE FUNCTION update_updated_at_column...` |
| 13 | Create triggers | Run all `CREATE TRIGGER` statements |
| 14 | Create user profile function | Run `CREATE FUNCTION handle_new_user...` |
| 15 | Create auth trigger | Run `CREATE TRIGGER on_auth_user_created...` |

**OR**: Simply copy and paste the entire `supabase/schema.sql` file into Supabase SQL Editor and run it all at once!

---

## 🔍 Quick Reference: Field Mappings

### Emergency Status Mapping

| App Display | Database Value | Notes |
|-------------|----------------|-------|
| "Sent" | `pending` | Default when created |
| "Accepted" | `accepted` | Response team accepted |
| "On the Way" | `on_the_way` | Response team en route |
| "Resolved" | `resolved` | Emergency completed |
| "Cancelled" | `cancelled` | User cancelled |

### Priority Levels

| Priority | Description |
|----------|-------------|
| `High` | Life-threatening, immediate response needed |
| `Medium` | Serious but not immediately life-threatening |
| `Low` | Minor emergency, can wait |

### User Roles

| Role | Permissions |
|------|-------------|
| `user` | Can create emergencies, view own emergencies, cancel own emergencies |
| `response_team` | Can view all emergencies, update status, send messages to any emergency |

---

## ✅ Verification Checklist

After running the SQL script, verify:

- [ ] `users` table exists with 6 columns
- [ ] `emergencies` table exists with 11 columns
- [ ] `emergency_messages` table exists with 6 columns
- [ ] All tables have RLS enabled (check in Supabase dashboard)
- [ ] All indexes are created (check in Supabase dashboard)
- [ ] Triggers are active (check in Supabase dashboard)
- [ ] Test: Sign up a user → Check if profile is auto-created in `users` table
- [ ] Test: Create an emergency → Check if it appears in `emergencies` table
- [ ] Test: Try accessing another user's emergency → Should be blocked by RLS

---

## 📝 Notes

1. **All SQL is in `supabase/schema.sql`** - Copy and paste into Supabase SQL Editor
2. **RLS is enabled by default** - Security is enforced at database level
3. **Triggers run automatically** - No manual intervention needed
4. **Indexes improve performance** - Especially for large datasets
5. **CASCADE deletes** - Deleting a user deletes their emergencies and messages

---

**Ready to use!** Just run the SQL script in Supabase SQL Editor. 🚀






