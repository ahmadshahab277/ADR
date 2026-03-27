# Troubleshooting: Response Team Not Seeing Emergencies

## Problem
When a user sends an emergency, it doesn't show up in the response team dashboard.

## Common Causes & Solutions

### 1. ✅ Check User Authentication

**Issue**: Response team user is not authenticated.

**Solution**:
1. Make sure the response team user is signed in
2. Check the browser console for authentication errors
3. Verify the user session is active in Supabase

**How to Check**:
- Look for console messages: `✅ Response Team: Fetching emergencies from Supabase`
- If you see `⚠️ Response Team: Not authenticated`, the user needs to sign in again

### 2. ✅ Check User Role in Database

**Issue**: User doesn't have `response_team` role in the `users` table.

**Solution**:
1. Go to Supabase Dashboard → Table Editor → `users`
2. Find your response team user
3. Verify the `role` column is set to `response_team` (not `user`)

**SQL Fix** (if needed):
```sql
UPDATE public.users 
SET role = 'response_team' 
WHERE email = 'your-response-team-email@example.com';
```

### 3. ✅ Check RLS Policies

**Issue**: Row Level Security (RLS) policies are blocking access.

**Solution**:
1. Go to Supabase Dashboard → Authentication → Policies
2. Check the `emergencies` table policies
3. Verify these policies exist:
   - "Response teams can view all emergencies" (SELECT)
   - "Response teams can update emergencies" (UPDATE)

**Re-run SQL Schema** (if policies are missing):
1. Go to SQL Editor
2. Run the `supabase/schema.sql` file again
3. This will recreate all RLS policies

### 4. ✅ Check Emergency Creation

**Issue**: Emergencies are being created but not saved to Supabase.

**Solution**:
1. Check browser console when user creates emergency
2. Look for: `✅ Emergency created successfully` or `❌ Supabase create emergency error`
3. If you see RLS errors, the user creating the emergency might not be authenticated

**How to Check**:
- User must be signed in when creating emergency
- Check console for authentication errors

### 5. ✅ Check Real-Time Subscriptions

**Issue**: Real-time updates not working.

**Solution**:
1. The response dashboard now subscribes to real-time updates
2. Check browser console for subscription errors
3. Verify Supabase Realtime is enabled in your project

**Enable Realtime** (if needed):
1. Go to Supabase Dashboard → Database → Replication
2. Enable replication for `emergencies` table
3. Or run this SQL:
```sql
ALTER PUBLICATION supabase_realtime ADD TABLE public.emergencies;
```

### 6. ✅ Check Database Connection

**Issue**: Supabase connection is failing.

**Solution**:
1. Check `lib/config/supabase_config.dart` has correct URL and key
2. Verify internet connection
3. Check Supabase project is active (not paused)

## Debugging Steps

### Step 1: Check Console Logs

Open browser console (F12) and look for:
- `✅ Response Team: Fetching emergencies from Supabase` - Good!
- `⚠️ Response Team: Not authenticated` - Need to sign in
- `❌ Supabase get emergencies error` - Check error details
- `✅ Response Team: Fetched X emergencies` - Success!

### Step 2: Verify User Role

Run this in Supabase SQL Editor:
```sql
SELECT id, email, role FROM public.users WHERE role = 'response_team';
```

You should see your response team user with `role = 'response_team'`.

### Step 3: Test Emergency Creation

1. Sign in as a regular user
2. Create an emergency
3. Check console for: `✅ Emergency created successfully`
4. Check Supabase Table Editor → `emergencies` table
5. Verify the emergency was created

### Step 4: Test Response Team View

1. Sign in as response team
2. Go to response dashboard
3. Check console for: `✅ Response Team: Fetched X emergencies`
4. If X = 0, check RLS policies

## Quick Fix Checklist

- [ ] Response team user is signed in
- [ ] Response team user has `role = 'response_team'` in database
- [ ] RLS policies exist for `emergencies` table
- [ ] User creating emergency is authenticated
- [ ] Supabase connection is working
- [ ] Real-time subscriptions are enabled
- [ ] No console errors

## SQL Commands for Quick Fix

### Check User Role:
```sql
SELECT id, email, role FROM public.users;
```

### Update User Role:
```sql
UPDATE public.users 
SET role = 'response_team' 
WHERE email = 'your-email@example.com';
```

### Check RLS Policies:
```sql
SELECT * FROM pg_policies WHERE tablename = 'emergencies';
```

### Enable Realtime (if needed):
```sql
ALTER PUBLICATION supabase_realtime ADD TABLE public.emergencies;
```

### Check Emergencies:
```sql
SELECT id, user_id, emergency_type, status, created_at 
FROM public.emergencies 
ORDER BY created_at DESC;
```

## Still Not Working?

1. **Clear browser cache and reload**
2. **Sign out and sign back in** (both user and response team)
3. **Check Supabase dashboard logs** for errors
4. **Verify Supabase project is not paused**
5. **Check network tab** in browser DevTools for failed requests

---

**Note**: The app now has better error logging. Check the browser console for detailed error messages that will help identify the exact issue.


