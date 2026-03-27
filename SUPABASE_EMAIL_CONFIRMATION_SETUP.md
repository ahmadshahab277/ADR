# Supabase Email Confirmation Setup Guide

## Issue: "Email not confirmed" Error

By default, Supabase requires users to confirm their email address before they can sign in. This can cause authentication errors in development.

## Solution: Disable Email Confirmation (Recommended for Development)

### Steps to Disable Email Confirmation:

1. **Go to your Supabase Dashboard**
   - Navigate to: https://supabase.com/dashboard
   - Select your project: `jwqsyjniywbvvzymjiih`

2. **Open Authentication Settings**
   - Click on **"Authentication"** in the left sidebar
   - Click on **"Providers"** tab
   - Find **"Email"** provider

3. **Disable Email Confirmation**
   - Toggle **"Confirm email"** to **OFF**
   - This allows users to sign in immediately after signup without email confirmation

4. **Save Changes**
   - Click **"Save"** at the bottom of the page

### Alternative: Keep Email Confirmation Enabled

If you want to keep email confirmation enabled:

1. Users will receive a confirmation email after signup
2. They must click the confirmation link before signing in
3. The app will show a helpful error message: "Please check your email and confirm your account"

### For Production:

- **Keep email confirmation enabled** for security
- Users will need to verify their email addresses
- This prevents fake accounts and spam

## Testing After Disabling Email Confirmation

1. **Clear existing users** (if needed):
   - Go to Authentication > Users
   - Delete test users that haven't confirmed their email

2. **Test signup and sign-in**:
   - Create a new user account
   - You should be able to sign in immediately
   - No email confirmation required

3. **Test emergency creation**:
   - Sign in as a user
   - Create an emergency
   - It should work without RLS policy errors

## Troubleshooting

### Still getting "Email not confirmed" error?

1. **Check if email confirmation is actually disabled**:
   - Go to Authentication > Providers > Email
   - Verify "Confirm email" is OFF

2. **Clear app data**:
   - Uninstall and reinstall the app
   - Or clear app storage/cache

3. **Check Supabase logs**:
   - Go to Logs > Auth Logs
   - Look for authentication errors

### RLS Policy Errors?

If you're getting "new row violates row-level security policy":

1. **Verify user is authenticated**:
   - Check that `auth.uid()` is not null
   - User must be signed in successfully

2. **Check user profile exists**:
   - Go to Table Editor > users
   - Verify the user has a profile in `public.users` table

3. **Verify RLS policies are created**:
   - Run the SQL schema script again
   - Check that all policies exist in Authentication > Policies

---

**Note**: After disabling email confirmation, all new signups will work immediately. Existing unconfirmed users will still need to confirm their email or be deleted and recreated.


