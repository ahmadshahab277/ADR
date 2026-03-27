# MODULE 2: Supabase Backend Integration - Setup Guide

## 📋 Overview

This guide will help you set up Supabase backend integration for the Disaster SOS App.

## 🚀 Step-by-Step Setup

### 1. Create Supabase Account & Project

1. Go to [https://supabase.com](https://supabase.com)
2. Sign up for a free account (or sign in if you already have one)
3. Click "New Project"
4. Fill in:
   - **Project Name**: `disaster-sos-app` (or any name you prefer)
   - **Database Password**: Create a strong password (save it securely)
   - **Region**: Choose the closest region to your users
5. Click "Create new project"
6. Wait for the project to be created (takes 1-2 minutes)

### 2. Get Your Supabase Credentials

1. In your Supabase project dashboard, go to **Settings** (gear icon)
2. Click **API** in the left sidebar
3. You'll see:
   - **Project URL**: Something like `https://xxxxx.supabase.co`
   - **anon/public key**: A long string starting with `eyJ...`
4. Copy both values

### 3. Configure the App

1. Open `lib/config/supabase_config.dart`
2. Replace the placeholder values:
   ```dart
   static const String supabaseUrl = 'YOUR_SUPABASE_URL_HERE';
   static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY_HERE';
   ```
3. Paste your actual values:
   ```dart
   static const String supabaseUrl = 'https://xxxxx.supabase.co';
   static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...';
   ```

### 4. Create Database Tables

1. In your Supabase dashboard, go to **SQL Editor**
2. Click **New Query**
3. Open the file `supabase/schema.sql` from this project
4. Copy the entire contents
5. Paste into the SQL Editor
6. Click **Run** (or press Ctrl+Enter)
7. You should see "Success. No rows returned"

### 5. Verify Tables Were Created

1. Go to **Table Editor** in the Supabase dashboard
2. You should see three tables:
   - `users`
   - `emergencies`
   - `emergency_messages`

### 6. Test the Integration

1. Run the Flutter app:
   ```bash
   flutter run
   ```
2. Try signing up a new user
3. Check Supabase dashboard → **Authentication** → **Users** to see if the user was created
4. Check **Table Editor** → `users` to see the user profile

## 🔒 Security (Row Level Security)

The schema includes Row Level Security (RLS) policies that ensure:
- Users can only see their own emergencies
- Response teams can see all emergencies
- Only response teams can update emergency status
- Users can only update their own profile

These policies are automatically enforced by Supabase.

## 🔄 Offline Fallback

The app is designed to work offline:
- If Supabase is unavailable, it falls back to local storage (SharedPreferences)
- When internet returns, you can manually sync data (future feature)
- All offline features from Module 1 continue to work

## 📱 Testing Checklist

- [ ] Sign up a new user (check Supabase Auth)
- [ ] Login with the user (check session persistence)
- [ ] Create an emergency (check `emergencies` table)
- [ ] View emergencies as Response Team (check RLS policies)
- [ ] Update emergency status (check real-time updates)
- [ ] Test offline mode (disable internet, app should still work)

## 🐛 Troubleshooting

### "Supabase not configured" warning
- Make sure you've updated `supabase_config.dart` with your credentials
- Restart the app after changing config

### "Table does not exist" error
- Make sure you ran the SQL schema in Supabase SQL Editor
- Check that all three tables were created

### Authentication fails
- Check that email confirmation is disabled in Supabase Auth settings (for testing)
- Or verify your email if confirmation is enabled

### Real-time updates not working
- Check that Realtime is enabled in Supabase dashboard → Settings → API
- Make sure you're subscribed to the correct channels

## 📚 Next Steps

1. **Enable Email Confirmation** (optional): In Supabase Auth settings
2. **Add Email Templates**: Customize signup/login emails
3. **Set up Backup**: Export database regularly
4. **Monitor Usage**: Check Supabase dashboard for API usage

## 🆘 Support

If you encounter issues:
1. Check Supabase dashboard logs
2. Check Flutter console for error messages
3. Verify all credentials are correct
4. Ensure database schema was created successfully

---

**Note**: The free tier of Supabase includes:
- 500 MB database storage
- 2 GB bandwidth
- 50,000 monthly active users
- Unlimited API requests

This is sufficient for development and small-scale production use.






