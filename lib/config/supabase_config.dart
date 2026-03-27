/// MODULE 2: Supabase Configuration
/// 
/// This file contains Supabase project configuration.
/// 
/// SETUP INSTRUCTIONS:
/// 1. Go to https://supabase.com and create a free account
/// 2. Create a new project
/// 3. Go to Project Settings > API
/// 4. Copy your Project URL and anon/public key
/// 5. Replace the placeholder values below with your actual credentials
/// 
/// IMPORTANT: For production, use environment variables or secure storage
/// to avoid committing credentials to version control.
library;

class SupabaseConfig {
  // Supabase project URL
  static const String supabaseUrl = 'https://jwqsyjniywbvvzymjiih.supabase.co';
  
  // Supabase anon/public key (safe to use in client-side code)
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imp3cXN5am5peXdidnZ6eW1qaWloIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjY5Mjk4ODMsImV4cCI6MjA4MjUwNTg4M30.g21ufQuT_zYre0XB-us5pDOwBFvdgQ6NxKHqfxRvIIs';
  
  /// Check if Supabase is configured
  static bool get isConfigured {
    return supabaseUrl != 'YOUR_SUPABASE_URL_HERE' &&
           supabaseAnonKey != 'YOUR_SUPABASE_ANON_KEY_HERE';
  }
}


