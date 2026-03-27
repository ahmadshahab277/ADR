import 'package:shared_preferences/shared_preferences.dart';

/// NEW FEATURE: Language Service
/// Manages multi-language support (English/Urdu)
class LanguageService {
  static const String _keyLanguage = 'app_language';
  static const String _english = 'en';
  static const String _urdu = 'ur';

  /// Get current language
  Future<String> getCurrentLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyLanguage) ?? _english;
  }

  /// Set language
  Future<void> setLanguage(String language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLanguage, language);
  }

  /// Get localized string
  String getLocalizedString(String key, String language) {
    final translations = _getTranslations(language);
    return translations[key] ?? key;
  }

  /// Get all translations for a language
  Map<String, String> _getTranslations(String language) {
    if (language == _urdu) {
      return _urduTranslations;
    }
    return _englishTranslations;
  }

  // English translations
  static const Map<String, String> _englishTranslations = {
    'app_name': 'Disaster SOS',
    'welcome': 'Welcome',
    'start_emergency_chat': 'Start Emergency Chat',
    'emergency_history': 'Emergency History',
    'cancel_emergency': 'Cancel Emergency',
    'chat_with_team': 'Chat with Response Team',
    'what_type_emergency': 'What type of emergency are you facing?',
    'priority_level': 'Priority Level',
    'description': 'Description',
    'location': 'Location',
    'status': 'Status',
    'sent': 'Sent',
    'accepted': 'Accepted',
    'on_the_way': 'On the Way',
    'resolved': 'Resolved',
    'high': 'High',
    'medium': 'Medium',
    'low': 'Low',
  };

  // Urdu translations
  static const Map<String, String> _urduTranslations = {
    'app_name': 'ڈیزاسٹر ایس او ایس',
    'welcome': 'خوش آمدید',
    'start_emergency_chat': 'ایمرجنسی چیٹ شروع کریں',
    'emergency_history': 'ایمرجنسی تاریخ',
    'cancel_emergency': 'ایمرجنسی منسوخ کریں',
    'chat_with_team': 'ریسپانس ٹیم کے ساتھ چیٹ کریں',
    'what_type_emergency': 'آپ کو کس قسم کی ایمرجنسی کا سامنا ہے؟',
    'priority_level': 'ترجیحی سطح',
    'description': 'تفصیل',
    'location': 'مقام',
    'status': 'حالت',
    'sent': 'بھیجا گیا',
    'accepted': 'قبول کیا گیا',
    'on_the_way': 'راستے میں',
    'resolved': 'حل شدہ',
    'high': 'زیادہ',
    'medium': 'درمیانی',
    'low': 'کم',
  };
}











