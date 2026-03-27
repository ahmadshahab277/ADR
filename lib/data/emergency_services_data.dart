// emergency_services_data.dart
// OFFLINE EMERGENCY SERVICES – PAKISTAN
// Used for SOS Call & Emergency Support Screen

/// Emergency Service Model
/// OFFLINE SOS FEATURE: Represents an emergency service with contact information
class EmergencyService {
  final String name;
  final String number;
  final String category;
  final String description;

  EmergencyService({
    required this.name,
    required this.number,
    required this.category,
    required this.description,
  });

  /// Convert to Map for storage/display
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'number': number,
      'category': category,
      'description': description,
    };
  }
}

/// OFFLINE SOS FEATURE: Pakistan Emergency Services List
final List<EmergencyService> emergencyServicesPakistan = [
  // 🚨 CORE NATIONAL EMERGENCY SERVICES
  EmergencyService(
    name: "Police Emergency",
    number: "15",
    category: "Security",
    description: "Immediate police assistance nationwide",
  ),
  EmergencyService(
    name: "Rescue 1122",
    number: "1122",
    category: "Medical / Rescue",
    description: "Ambulance, fire & disaster response",
  ),
  EmergencyService(
    name: "Fire Brigade",
    number: "16",
    category: "Fire",
    description: "Fire emergency response service",
  ),

  // 🚑 AMBULANCE & MEDICAL SERVICES
  EmergencyService(
    name: "Edhi Ambulance",
    number: "115",
    category: "Medical",
    description: "Nationwide ambulance service",
  ),
  EmergencyService(
    name: "Chhipa Ambulance",
    number: "1020",
    category: "Medical",
    description: "Emergency ambulance service",
  ),
  EmergencyService(
    name: "Aman Ambulance (Karachi)",
    number: "1021",
    category: "Medical",
    description: "Advanced ambulance service in Karachi",
  ),
  EmergencyService(
    name: "Health Helpline",
    number: "1166",
    category: "Medical",
    description: "Medical advice and guidance",
  ),

  // 🛡️ SECURITY & SPECIAL FORCES
  EmergencyService(
    name: "Pakistan Rangers",
    number: "1101",
    category: "Security",
    description: "Security assistance (Sindh & Punjab)",
  ),
  EmergencyService(
    name: "CPLC (Karachi)",
    number: "1102",
    category: "Security",
    description: "Citizen-Police Liaison Committee",
  ),
  EmergencyService(
    name: "NACTA",
    number: "1717",
    category: "Security",
    description: "Counter-terrorism coordination",
  ),
  EmergencyService(
    name: "Bomb Disposal Unit",
    number: "1332",
    category: "Security",
    description: "Bomb threat & explosives handling",
  ),

  // 🚦 ROAD & TRANSPORT EMERGENCY
  EmergencyService(
    name: "Motorway Police",
    number: "130",
    category: "Road",
    description: "Highway and motorway assistance",
  ),

  // 🌊 DISASTER & UTILITIES
  EmergencyService(
    name: "Disaster Management Authority",
    number: "1122",
    category: "Disaster",
    description: "Flood, earthquake & disaster response",
  ),
  EmergencyService(
    name: "Gas Emergency (Sui Gas)",
    number: "1199",
    category: "Utility",
    description: "Gas leakage and pipeline emergencies",
  ),

  // 🚑 MEDICAL & HEALTH SUPPORT
  EmergencyService(
    name: "Poison Control Center",
    number: "1166",
    category: "Medical",
    description: "Poison control and medical emergency advice",
  ),
  EmergencyService(
    name: "Mental Health Helpline",
    number: "1033",
    category: "Medical",
    description: "Mental health crisis support and counseling",
  ),
  EmergencyService(
    name: "Blood Bank (Punjab)",
    number: "1133",
    category: "Medical",
    description: "Blood bank emergency services in Punjab",
  ),
  EmergencyService(
    name: "Blood Bank (Sindh)",
    number: "1134",
    category: "Medical",
    description: "Blood bank emergency services in Sindh",
  ),
  EmergencyService(
    name: "Jinnah Hospital Emergency",
    number: "021-99201245",
    category: "Medical",
    description: "Jinnah Postgraduate Medical Center emergency",
  ),
  EmergencyService(
    name: "Aga Khan Hospital Emergency",
    number: "021-111-911-911",
    category: "Medical",
    description: "Aga Khan University Hospital emergency services",
  ),
  EmergencyService(
    name: "Shaukat Khanum Emergency",
    number: "042-35905000",
    category: "Medical",
    description: "Shaukat Khanum Memorial Cancer Hospital emergency",
  ),

  // 👩‍🦰 WOMEN & CHILD PROTECTION
  EmergencyService(
    name: "Women Helpline",
    number: "1094",
    category: "Women & Child",
    description: "National women emergency helpline",
  ),
  EmergencyService(
    name: "Child Protection Bureau",
    number: "1121",
    category: "Women & Child",
    description: "Child abuse and protection services",
  ),
  EmergencyService(
    name: "Domestic Violence Helpline",
    number: "1099",
    category: "Women & Child",
    description: "Domestic violence and abuse support",
  ),
  EmergencyService(
    name: "Missing Children Helpline",
    number: "1098",
    category: "Women & Child",
    description: "Report and locate missing children",
  ),
  EmergencyService(
    name: "Aurat Foundation Helpline",
    number: "0800-22122",
    category: "Women & Child",
    description: "Women rights and protection services",
  ),
  EmergencyService(
    name: "Child Protection Authority",
    number: "1121",
    category: "Women & Child",
    description: "Child protection and welfare services",
  ),

  // 🌊 DISASTER & RELIEF ORGANIZATIONS
  EmergencyService(
    name: "Pakistan Red Crescent",
    number: "111-140-140",
    category: "Disaster",
    description: "Red Crescent disaster relief and medical services",
  ),
  EmergencyService(
    name: "Edhi Foundation",
    number: "115",
    category: "Disaster",
    description: "Edhi Foundation disaster relief and rescue",
  ),
  EmergencyService(
    name: "Al-Khidmat Foundation",
    number: "111-114-114",
    category: "Disaster",
    description: "Al-Khidmat disaster relief and social services",
  ),
  EmergencyService(
    name: "PDMA Punjab",
    number: "042-99200001",
    category: "Disaster",
    description: "Punjab Disaster Management Authority",
  ),
  EmergencyService(
    name: "PDMA Sindh",
    number: "021-99200001",
    category: "Disaster",
    description: "Sindh Disaster Management Authority",
  ),
  EmergencyService(
    name: "PDMA Khyber Pakhtunkhwa",
    number: "091-9210001",
    category: "Disaster",
    description: "KP Disaster Management Authority",
  ),
  EmergencyService(
    name: "PDMA Balochistan",
    number: "081-9200001",
    category: "Disaster",
    description: "Balochistan Disaster Management Authority",
  ),
  EmergencyService(
    name: "Flood Relief Helpline",
    number: "1122",
    category: "Disaster",
    description: "National flood relief and rescue coordination",
  ),

  // 👮 LAW & SAFETY SUPPORT
  EmergencyService(
    name: "Cyber Crime Reporting",
    number: "1991",
    category: "Security",
    description: "FIA cyber crime reporting and investigation",
  ),
  EmergencyService(
    name: "Anti-Harassment Helpline",
    number: "1099",
    category: "Security",
    description: "Harassment complaint and support helpline",
  ),
  EmergencyService(
    name: "Human Rights Commission",
    number: "042-35845969",
    category: "Security",
    description: "Human rights violations reporting",
  ),
  EmergencyService(
    name: "Anti-Trafficking Unit",
    number: "15",
    category: "Security",
    description: "Human trafficking reporting to police",
  ),
  EmergencyService(
    name: "FIA Helpline",
    number: "1991",
    category: "Security",
    description: "Federal Investigation Agency emergency",
  ),
  EmergencyService(
    name: "Anti-Corruption Helpline",
    number: "1334",
    category: "Security",
    description: "Corruption and fraud reporting",
  ),

  // 🚧 UTILITY & INFRASTRUCTURE EMERGENCIES
  EmergencyService(
    name: "WAPDA Emergency",
    number: "118",
    category: "Utility",
    description: "Electricity emergency and power outage reporting",
  ),
  EmergencyService(
    name: "K-Electric Emergency",
    number: "118",
    category: "Utility",
    description: "K-Electric power emergency (Karachi)",
  ),
  EmergencyService(
    name: "LESCO Emergency",
    number: "118",
    category: "Utility",
    description: "Lahore Electric Supply Company emergency",
  ),
  EmergencyService(
    name: "Water & Sewerage Emergency",
    number: "1335",
    category: "Utility",
    description: "Water supply and sewerage emergency services",
  ),
  EmergencyService(
    name: "PTCL Emergency",
    number: "1218",
    category: "Utility",
    description: "PTCL telecom service disruption emergency",
  ),
  EmergencyService(
    name: "Jazz Emergency",
    number: "111",
    category: "Utility",
    description: "Jazz mobile network emergency support",
  ),
  EmergencyService(
    name: "Telenor Emergency",
    number: "345",
    category: "Utility",
    description: "Telenor mobile network emergency support",
  ),
  EmergencyService(
    name: "Ufone Emergency",
    number: "333",
    category: "Utility",
    description: "Ufone mobile network emergency support",
  ),
];

/// OFFLINE SOS FEATURE: Get emergency service by category
List<EmergencyService> getEmergencyServicesByCategory(String category) {
  return emergencyServicesPakistan
      .where((service) => service.category == category)
      .toList();
}

/// OFFLINE SOS FEATURE: Get primary emergency number for emergency type
/// Maps app emergency types to Pakistan emergency services
String getPrimaryEmergencyNumber(String emergencyType) {
  switch (emergencyType.toLowerCase()) {
    case 'fire':
      // Fire Brigade
      return '16';
    case 'medical':
      // Rescue 1122 (primary medical/rescue)
      return '1122';
    case 'crime':
      // Police Emergency
      return '15';
    case 'flood':
      // Disaster Management Authority
      return '1122';
    case 'accident':
      // Rescue 1122 (handles accidents)
      return '1122';
    case 'other':
      // Police Emergency (default)
      return '15';
    default:
      return '15'; // Police as default
  }
}

/// OFFLINE SOS FEATURE: Get all services for a specific emergency type
List<EmergencyService> getServicesForEmergencyType(String emergencyType) {
  switch (emergencyType.toLowerCase()) {
    case 'fire':
      return emergencyServicesPakistan
          .where((s) => s.category == 'Fire')
          .toList();
    case 'medical':
      return emergencyServicesPakistan
          .where((s) => s.category == 'Medical' || s.category == 'Medical / Rescue')
          .toList();
    case 'crime':
      return emergencyServicesPakistan
          .where((s) => s.category == 'Security')
          .toList();
    case 'flood':
      return emergencyServicesPakistan
          .where((s) => s.category == 'Disaster')
          .toList();
    case 'accident':
      return emergencyServicesPakistan
          .where((s) => s.category == 'Medical / Rescue' || s.category == 'Road')
          .toList();
    default:
      return emergencyServicesPakistan
          .where((s) => s.category == 'Security')
          .toList();
  }
}

/// OFFLINE SOS FEATURE: Get all categories available
List<String> getAllCategories() {
  final categories = emergencyServicesPakistan
      .map((s) => s.category)
      .toSet()
      .toList();
  categories.sort();
  return categories;
}

/// OFFLINE SOS FEATURE: Get service by phone number
EmergencyService? getServiceByNumber(String number) {
  try {
    return emergencyServicesPakistan.firstWhere(
      (s) => s.number == number,
    );
  } catch (e) {
    return null;
  }
}

