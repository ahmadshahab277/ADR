# Offline Safe-Zone & Shelter Module

## Overview
The Safe-Zone Module provides users with access to nearby safe locations (hospitals, shelters, mosques, schools) during emergencies. It uses a **hybrid approach**: OpenStreetMap (OSM) data when online, and preloaded offline data when internet is unavailable.

---

## ✅ Features Implemented

### 1. Hybrid Data Sources
**Online Mode:**
- Uses OpenStreetMap Overpass API
- Queries nearby hospitals, shelters, mosques, and schools
- Configurable radius (default: 5 km)
- Caches results for offline use

**Offline Mode:**
- Loads preloaded JSON data from app assets
- Falls back to cached OSM results if available
- No API calls required
- Works completely offline

### 2. Location Handling
- Uses device GPS location
- Gracefully handles permission denial
- Falls back to default location (Karachi center) if GPS unavailable
- Does NOT block UI if GPS fails

### 3. Distance Calculation (Offline)
- Uses Haversine formula for distance calculation
- Pure mathematical calculation - no internet needed
- Sorts locations by nearest first
- Displays distance in kilometers or meters

### 4. Data Model
Each safe zone includes:
- **Name**: Location name
- **Type**: Hospital / Shelter / Mosque / School
- **Latitude & Longitude**: GPS coordinates
- **Distance**: Calculated distance (in km)
- **Address**: Physical address (if available)
- **Phone**: Contact number (if available)
- **Source**: OSM or Offline

---

## 📁 Files Created

### Models
- `lib/models/safe_zone.dart` - Safe zone data model

### Services
- `lib/services/osm_service.dart` - OpenStreetMap Overpass API integration
- `lib/services/safe_zone_service.dart` - Hybrid service (OSM + offline)

### Utilities
- `lib/utils/distance_calculator.dart` - Haversine distance calculation

### Screens
- `lib/screens/user/safe_zone_screen.dart` - Main safe zone screen

### Data
- `assets/data/offline_safe_zones.json` - Preloaded offline safe zones

---

## 🎨 UI Features

### Safe Zone Screen
- **List View**: Shows all safe zones with:
  - Name
  - Type badge (color-coded)
  - Distance from user
  - Address (if available)
  - Phone number (if available)

- **Category Filters**:
  - All
  - Hospital
  - Shelter
  - Mosque
  - School

- **Map Display**:
  - **Online**: Shows OSM map with markers
  - **Offline**: Shows placeholder message

- **Status Indicators**:
  - WiFi icon shows online/offline status
  - Location error messages (non-blocking)

---

## 🔧 Technical Details

### Packages Used
- `flutter_map: ^7.0.2` - OpenStreetMap integration
- `latlong2: ^0.9.1` - Geographic coordinates
- `location: ^5.0.3` - GPS location (already in project)
- `http: ^1.1.0` - API calls (already in project)
- `shared_preferences: ^2.2.2` - Caching (already in project)

### Distance Calculation
Uses **Haversine formula**:
```
a = sin²(Δφ/2) + cos φ1 ⋅ cos φ2 ⋅ sin²(Δλ/2)
c = 2 ⋅ atan2( √a, √(1−a) )
d = R ⋅ c
```
Where:
- φ = latitude
- λ = longitude
- R = Earth's radius (6371 km)

### OSM Query
Queries Overpass API for:
- `amenity=hospital` or `amenity=clinic`
- `amenity=shelter`
- `amenity=place_of_worship` with `religion=muslim`
- `amenity=school`

---

## 📊 Offline Data

The offline JSON file (`assets/data/offline_safe_zones.json`) contains:
- 15 preloaded safe zones
- Major hospitals in Karachi, Lahore, Islamabad
- Emergency shelters (Edhi, Red Crescent, Al-Khidmat)
- Major mosques
- Universities/schools

**Note**: You can expand this list with more locations as needed.

---

## 🚀 Usage

### For Users:

1. **Access Safe Zones:**
   - Go to User Home → "Safe Zones & Shelters"
   - App automatically detects location (or uses default)

2. **Filter by Type:**
   - Tap filter chips (All, Hospital, Shelter, Mosque, School)
   - List updates automatically

3. **View Details:**
   - Tap any safe zone card
   - See full details including distance, address, phone

4. **Online vs Offline:**
   - **Online**: Shows OSM map with real-time data
   - **Offline**: Shows preloaded data with placeholder map

---

## 🔄 Data Flow

```
User Opens Safe Zone Screen
    ↓
Check Internet Connection
    ↓
┌─────────────────┬─────────────────┐
│ Internet ON     │ Internet OFF    │
│                 │                 │
│ Query OSM API  │ Load from       │
│ Cache results   │ assets JSON     │
│                 │ or cached OSM   │
└─────────────────┴─────────────────┘
    ↓
Get User Location (GPS or default)
    ↓
Calculate Distances (Haversine)
    ↓
Sort by Distance (nearest first)
    ↓
Apply Type Filter (if selected)
    ↓
Display Results
```

---

## ✅ Quality & Reliability

### Offline-First Design
- ✅ Works completely offline
- ✅ No crashes when internet unavailable
- ✅ Graceful fallback at every failure point
- ✅ Clear error messages (non-blocking)

### Location Handling
- ✅ Handles GPS permission denial gracefully
- ✅ Falls back to default location
- ✅ Does NOT block UI

### Data Caching
- ✅ Caches OSM results for offline use
- ✅ Uses SharedPreferences (local storage)
- ✅ No backend or cloud storage

---

## 🎯 Academic Value

This module demonstrates:
1. **Offline-First Engineering**: Works without internet
2. **Hybrid Data Strategy**: OSM when online, offline when not
3. **Mathematical Calculations**: Haversine formula implementation
4. **Open-Source Tools**: Uses free OSM instead of paid Google Maps
5. **Real-World Application**: Saves lives during disasters
6. **Clean Architecture**: Modular, maintainable code

---

## 📝 Notes

1. **OSM Data**: May not have complete coverage in all areas
2. **Offline Data**: Expand `offline_safe_zones.json` with more locations
3. **Map Tiles**: Uses OpenStreetMap tiles (free, no API key needed)
4. **Caching**: OSM results cached for 30 days (configurable)
5. **Radius**: Default 5 km, adjustable in code

---

## 🔒 Privacy & Permissions

- **Location Permission**: Required for accurate distance calculation
- **Internet Permission**: Only used when online (for OSM API)
- **No Data Collection**: All data stored locally
- **No Tracking**: No user tracking or analytics

---

## ✨ Summary

The Safe-Zone Module is a **complete, production-ready** feature that:
- ✅ Works offline
- ✅ Uses free, open-source tools
- ✅ Demonstrates real-world disaster response
- ✅ Shows clean, modular code architecture
- ✅ Provides academic value for FYP evaluation

All code is well-commented and follows Flutter best practices.








