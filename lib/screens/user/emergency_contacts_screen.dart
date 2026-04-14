import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:location/location.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/language_service.dart';
import '../../services/storage_service.dart';
import '../../services/sos_call_service.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/bottom_nav_bar.dart';

/// Emergency Contacts Screen
/// OFFLINE SOS FEATURE: Manage emergency contacts
/// Add, edit, delete contacts and call them instantly
class EmergencyContactsScreen extends StatefulWidget {
  const EmergencyContactsScreen({super.key});

  @override
  State<EmergencyContactsScreen> createState() =>
      _EmergencyContactsScreenState();
}

class _EmergencyContactsScreenState extends State<EmergencyContactsScreen> {
  static const Color _bgColor = Color(0xFFF3F4F4);
  static const Color _primaryColor = Color(0xFF853953);
  static const Color _secondaryColor = Color(0xFF612D53);
  static const Color _textColor = Color(0xFF2C2C2C);

  final StorageService _storageService = StorageService();
  final LanguageService _languageService = LanguageService();
  final SOSCallService _sosService = SOSCallService();
  final Location _location = Location();
  List<Map<String, dynamic>> _contacts = [];
  bool _isLoading = true;
  bool _isSendingLocation = false;
  bool _isSavingContact = false;
  String _currentLanguage = 'en';

  bool get _isUrdu => _currentLanguage == 'ur';
  String _tr(String en, String ur) => _isUrdu ? ur : en;

  @override
  void initState() {
    super.initState();
    // Defer loading to after first frame to avoid debug pauses
    // when SharedPreferences is first accessed (common on web).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadLanguage();
      _loadContacts();
    });
  }

  Future<void> _loadLanguage() async {
    try {
      final lang = await _languageService.getCurrentLanguage();
      if (!mounted) return;
      setState(() => _currentLanguage = lang);
    } catch (_) {
      if (!mounted) return;
      setState(() => _currentLanguage = 'en');
    }
  }

  /// OFFLINE SOS FEATURE: Load emergency contacts from storage
  Future<void> _loadContacts() async {
    try {
      if (mounted) {
        setState(() {
          _isLoading = true;
        });
      }

      final contacts = await _storageService.getEmergencyContacts();

      if (!mounted) return;
      setState(() {
        _contacts = contacts;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _contacts = [];
        _isLoading = false;
      });
    }
  }

  /// OFFLINE SOS FEATURE: Show add/edit contact dialog
  Future<void> _showContactDialog({Map<String, dynamic>? contact}) async {
    final nameController = TextEditingController(text: contact?['name']);
    final phoneController =
        TextEditingController(text: contact?['phoneNumber']);

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(contact == null ? _tr('Add Contact', 'رابطہ شامل کریں') : _tr('Edit Contact', 'رابطہ ترمیم کریں')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: _tr('Name', 'نام'),
                hintText: _tr('Enter contact name', 'رابطے کا نام درج کریں'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: phoneController,
              decoration: InputDecoration(
                labelText: _tr('Phone Number', 'فون نمبر'),
                hintText: _tr('Enter phone number', 'فون نمبر درج کریں'),
                border: const OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_tr('Cancel', 'منسوخ')),
          ),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              final rawPhone = phoneController.text.trim();
              final normalizedPhone =
                  rawPhone.replaceAll(RegExp(r'\s+'), '');
              final digitCount =
                  RegExp(r'\d').allMatches(normalizedPhone).length;

              if (name.isEmpty || normalizedPhone.isEmpty || digitCount < 7) {
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(
                    content: Text(
                      _tr(
                        'Enter a valid name and phone number.',
                        'براہ کرم درست نام اور فون نمبر درج کریں۔',
                      ),
                    ),
                    backgroundColor: Colors.orange,
                  ),
                );
                return;
              }

              Navigator.pop(context, {
                'name': name,
                'phoneNumber': normalizedPhone,
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
            ),
            child: Text(_tr('Save', 'محفوظ کریں')),
          ),
        ],
      ),
    );

    if (result != null && !_isSavingContact) {
      final normalizedPhone = result['phoneNumber'] ?? '';
      final duplicateExists = _contacts.any((c) =>
          (c['id']?.toString() ?? '') != (contact?['id']?.toString() ?? '') &&
          (c['phoneNumber']?.toString().replaceAll(RegExp(r'\s+'), '') ?? '') ==
              normalizedPhone);

      if (duplicateExists) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_tr(
              'This phone number already exists in contacts.',
              'یہ فون نمبر پہلے سے رابطوں میں موجود ہے۔',
            )),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      setState(() => _isSavingContact = true);
      final contactId = contact?['id'] ??
          DateTime.now().microsecondsSinceEpoch.toString();
      final success = await _storageService.saveEmergencyContact(
        contactId: contactId,
        name: result['name'] ?? '',
        phoneNumber: normalizedPhone,
      );
      if (mounted) setState(() => _isSavingContact = false);

      if (mounted) {
        if (success) {
          await _loadContacts();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(contact == null
                  ? _tr('Contact added', 'رابطہ شامل ہو گیا')
                  : _tr('Contact updated', 'رابطہ اپڈیٹ ہو گیا')),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_tr('Error saving contact', 'رابطہ محفوظ کرنے میں خرابی')),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  /// OFFLINE SOS FEATURE: Delete contact
  Future<void> _deleteContact(String contactId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_tr('Delete Contact', 'رابطہ حذف کریں')),
        content: Text(_tr('Are you sure you want to delete this contact?', 'کیا آپ واقعی اس رابطے کو حذف کرنا چاہتے ہیں؟')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_tr('Cancel', 'منسوخ')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
            ),
            child: Text(_tr('Delete', 'حذف کریں')),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final success = await _storageService.deleteEmergencyContact(contactId);
      if (mounted) {
        if (success) {
          _loadContacts();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_tr('Contact deleted', 'رابطہ حذف ہو گیا')),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_tr('Error deleting contact', 'رابطہ حذف کرنے میں خرابی')),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  /// OFFLINE SOS FEATURE: Call contact
  Future<void> _callContact(String phoneNumber) async {
    try {
      final success = await _sosService.makeCall(phoneNumber);
      if (!success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _tr(
                'Unable to open phone dialer automatically.\nPlease manually dial: $phoneNumber',
                'فون ڈائلر خودکار طور پر نہیں کھل سکا۔\nبراہ کرم خود یہ نمبر ملائیں: $phoneNumber',
              ),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );
      } else if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_tr('Opening phone dialer for $phoneNumber', '$phoneNumber کے لیے فون ڈائلر کھولا جا رہا ہے')),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_tr('Error: Please manually dial $phoneNumber', 'خرابی: براہ کرم خود یہ نمبر ملائیں $phoneNumber')),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  /// Send current location to contact via SMS
  Future<void> _sendLocationToContact(
      String phoneNumber, String contactName) async {
    if (_isSendingLocation) return;

    setState(() {
      _isSendingLocation = true;
    });

    try {
      // Check location service
      bool serviceEnabled = await _location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await _location.requestService();
        if (!serviceEnabled) {
          if (mounted) {
            setState(() => _isSendingLocation = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(_tr(
                    'Location services are disabled. Please enable them in settings.',
                    'لوکیشن سروسز بند ہیں۔ براہ کرم انہیں سیٹنگز میں فعال کریں۔')),
                backgroundColor: Colors.orange,
                duration: const Duration(seconds: 3),
              ),
            );
          }
          return;
        }
      }

      // Check location permission
      PermissionStatus permissionGranted = await _location.hasPermission();
      if (permissionGranted == PermissionStatus.denied) {
        permissionGranted = await _location.requestPermission();
        if (permissionGranted != PermissionStatus.granted) {
          if (mounted) {
            setState(() => _isSendingLocation = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(_tr(
                    'Location permission denied. Please grant location access.',
                    'لوکیشن کی اجازت مسترد ہے۔ براہ کرم لوکیشن رسائی دیں۔')),
                backgroundColor: Colors.orange,
                duration: const Duration(seconds: 3),
              ),
            );
          }
          return;
        }
      }

      // Get current location
      final locationData = await _location.getLocation().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Location request timed out');
        },
      );

      final lat = locationData.latitude ?? 0.0;
      final lng = locationData.longitude ?? 0.0;

      if (lat == 0.0 && lng == 0.0) {
        throw Exception('Unable to get location');
      }

      // Format location message with Google Maps link
      final googleMapsLink = 'https://www.google.com/maps?q=$lat,$lng';
      final message =
          'My current location: $lat, $lng\n\nOpen in Maps: $googleMapsLink\n\nSent from Disaster SOS App';

      // Create SMS URI
      final uri = Uri(
        scheme: 'sms',
        path: phoneNumber,
        queryParameters: {'body': message},
      );

      // Launch SMS app
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);

        if (mounted) {
          setState(() => _isSendingLocation = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_tr('Opening SMS to send location to $contactName', '$contactName کو مقام بھیجنے کے لیے SMS کھولا جا رہا ہے')),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } else {
        throw Exception('Unable to open SMS app');
      }
    } catch (e) {
      if (kDebugMode) print('Send location error: $e');

      if (mounted) {
        setState(() => _isSendingLocation = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _tr(
                'Error sending location: ${e.toString().contains('timeout') ? 'Location request timed out' : 'Unable to get location or open SMS app'}\nPlease manually send your location to $phoneNumber',
                'مقام بھیجنے میں خرابی: ${e.toString().contains('timeout') ? 'لوکیشن درخواست کا وقت ختم ہو گیا' : 'لوکیشن حاصل نہ ہو سکی یا SMS ایپ نہیں کھلی'}\nبراہ کرم اپنا مقام خود $phoneNumber کو بھیجیں',
              ),
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(120),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                _primaryColor,
                _secondaryColor,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: _secondaryColor.withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  IconButton(
                    icon:
                        Icon(MdiIcons.arrowLeft, color: Colors.white, size: 24),
                    onPressed: () => context.go('/user-home'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _tr('Emergency Contacts', 'ایمرجنسی رابطے'),
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            fontSize: 22,
                          ),
                        ),
                        Text(
                          _tr('Quickly call or share your location', 'جلدی کال کریں یا اپنا مقام شیئر کریں'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.add, color: Colors.white),
                      onPressed: () => _showContactDialog(),
                      tooltip: _tr('Add Contact', 'رابطہ شامل کریں'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                valueColor: const AlwaysStoppedAnimation<Color>(_primaryColor),
                backgroundColor: _primaryColor.withValues(alpha: 0.15),
              ),
            )
          : _contacts.isEmpty
              ? Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 28,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: _secondaryColor.withValues(alpha: 0.2)),
                      boxShadow: [
                        BoxShadow(
                          color: _secondaryColor.withValues(alpha: 0.08),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: EmptyStateWidget(
                      icon: Icons.contacts,
                      title: _tr('No emergency contacts', 'کوئی ایمرجنسی رابطہ موجود نہیں'),
                      description: _tr('Tap + to add a contact', '+ دبائیں اور رابطہ شامل کریں'),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: _contacts.length,
                  itemBuilder: (context, index) {
                    final contact = _contacts[index];
                    final contactName = contact['name'] as String;
                    final phoneNumber = contact['phoneNumber'] as String;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: Colors.white,
                        border: Border.all(color: _secondaryColor.withValues(alpha: 0.18)),
                        boxShadow: [
                          BoxShadow(
                            color: _secondaryColor.withValues(alpha: 0.08),
                            blurRadius: 16,
                            offset: const Offset(0, 7),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    _primaryColor,
                                    _secondaryColor,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.person,
                                  color: Colors.white, size: 28),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    contactName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                      color: _textColor,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    phoneNumber,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                      color: _textColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.location_on, color: _secondaryColor),
                                  onPressed: _isSendingLocation
                                      ? null
                                      : () => _sendLocationToContact(
                                          phoneNumber, contactName),
                                  tooltip: _tr('Send Location', 'مقام بھیجیں'),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.phone, color: _primaryColor),
                                  onPressed: () => _callContact(phoneNumber),
                                  tooltip: _tr('Call', 'کال'),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.edit, color: _secondaryColor),
                                  onPressed: () =>
                                      _showContactDialog(contact: contact),
                                  tooltip: _tr('Edit', 'ترمیم'),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: _primaryColor),
                                  onPressed: () =>
                                      _deleteContact(contact['id'] as String),
                                  tooltip: _tr('Delete', 'حذف'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      bottomNavigationBar:
          const BottomNavBar(currentRoute: '/emergency-contacts'),
    );
  }
}
