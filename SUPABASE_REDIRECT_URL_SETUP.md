# Supabase Email Confirmation Redirect URL Setup

## Issue: Email Confirmation Redirects to App

When you click the email confirmation link in Gmail, it redirects you to the app. This is because Supabase needs to know where to redirect users after they confirm their email.

## Understanding Redirect URLs

Supabase email confirmation links contain a redirect URL. When clicked:
1. User clicks link in email
2. Supabase confirms the email
3. User is redirected to the configured URL
4. The app can then handle the confirmation

## Configure Redirect URLs in Supabase

### Step 1: Go to Supabase Dashboard

1. Navigate to: https://supabase.com/dashboard
2. Select your project: `jwqsyjniywbvvzymjiih`
3. Go to **Authentication** → **URL Configuration**

### Step 2: Set Site URL

**For Web Development (Chrome/Localhost):**
- **Site URL**: `http://localhost:PORT` (where PORT is your Flutter web port, e.g., `http://localhost:60542`)
- This is the base URL for your app

### Step 3: Add Redirect URLs

**For Web Development:**
Add these redirect URLs (one per line):
```
http://localhost:60542
http://localhost:60542/auth/callback
http://localhost:*
```

**For Android App:**
Add these redirect URLs:
```
com.disaster.sos.app://auth/callback
disaster-sos://auth/callback
```

**For iOS App:**
Add these redirect URLs:
```
com.disaster.sos.app://auth/callback
disaster-sos://auth/callback
```

### Step 4: Configure Email Templates (Optional)

1. Go to **Authentication** → **Email Templates**
2. Click on **"Confirm signup"** template
3. The redirect URL in the email will be: `{{ .SiteURL }}/auth/callback?token={{ .Token }}&type=email`
4. You can customize this template if needed

## Recommended Setup for Development

### Option 1: Use Web Redirect (Recommended for Testing)

1. **Site URL**: `http://localhost:60542`
2. **Redirect URLs**:
   ```
   http://localhost:60542
   http://localhost:60542/auth/callback
   http://localhost:*
   ```

3. When user clicks email confirmation:
   - Opens in browser at `http://localhost:60542/auth/callback?token=...`
   - Your app can handle this URL and auto-login the user

### Option 2: Use Deep Link (For Mobile)

1. **Site URL**: `disaster-sos://auth/callback`
2. **Redirect URLs**:
   ```
   disaster-sos://auth/callback
   com.disaster.sos.app://auth/callback
   ```

3. When user clicks email confirmation:
   - Opens the app directly
   - App handles the deep link and confirms email

## Handle Redirect in Your App

### For Web (Flutter Web)

You need to handle the redirect URL in your app. Add this to your routing:

```dart
// In your router configuration
GoRoute(
  path: '/auth/callback',
  builder: (context, state) {
    // Extract token from URL
    final token = state.uri.queryParameters['token'];
    final type = state.uri.queryParameters['type'];
    
    if (token != null && type == 'email') {
      // Confirm email with Supabase
      // Then redirect to login or home
    }
    
    return const LoginScreen();
  },
),
```

### For Mobile (Deep Link)

Configure deep links in:
- **Android**: `android/app/src/main/AndroidManifest.xml`
- **iOS**: `ios/Runner/Info.plist`

## Quick Fix: Disable Email Confirmation

If you want to avoid redirect URLs entirely during development:

1. Go to **Authentication** → **Providers** → **Email**
2. Toggle **"Confirm email"** to **OFF**
3. Users can sign in immediately without email confirmation
4. No redirect URLs needed

## App Implementation

The app now includes an email confirmation handler at `/auth/callback`:

- When users click the email confirmation link, they'll be redirected to this route
- The app will process the confirmation and show a success message
- Users will then be automatically redirected to the login screen or home (if already authenticated)

**Route Added**: `/auth/callback` in `lib/main.dart`
**Screen Created**: `lib/screens/auth/email_confirmation_screen.dart`

## Testing Redirect URLs

1. **Sign up a new user** in your app
2. **Check email** for confirmation link
3. **Click the link** - it should redirect to your configured URL
4. **Verify** the user can now sign in

## Common Issues

### Issue: "Invalid redirect URL"

**Solution**: Make sure the redirect URL in the email matches one of your configured redirect URLs in Supabase.

### Issue: Redirect opens app but doesn't confirm email

**Solution**: You need to handle the redirect URL in your app code to extract the token and confirm the email with Supabase.

### Issue: Redirect goes to wrong page

**Solution**: Check your Site URL and Redirect URLs in Supabase dashboard. Make sure they match your app's URL scheme.

## Production Setup

For production, use your actual domain:

1. **Site URL**: `https://yourdomain.com`
2. **Redirect URLs**:
   ```
   https://yourdomain.com
   https://yourdomain.com/auth/callback
   ```

---

**Note**: The redirect behavior is normal and expected. You just need to configure the correct URLs for your app's environment (web, Android, iOS).

