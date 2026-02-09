# WiseBite Flutter App - Integration & Deployment Guide

## Overview

This guide covers the complete integration of the WiseBite Flutter Android app with the Python FastAPI backend, including app usage monitoring, nudge generation, and deployment.

---

## Part 1: Backend Setup

### Prerequisites
- Python 3.11+
- pip or uv package manager
- API Keys: Gemini, Spoonacular

### Installation

```bash
cd /home/ubuntu/wisebite-backend/python-backend

# Install dependencies
python3 -m pip install -e .

# Create .env file with API keys
cat > .env << 'EOF'
# Application
DEBUG=false
LOG_LEVEL=INFO

# Gemini API
GEMINI_API_KEY="your-gemini-api-key"

# Spoonacular API
SPOONACULAR_API_KEY="your-spoonacular-api-key"

# Azure Storage (production)
AZURE_STORAGE_CONNECTION=""
USE_IN_MEMORY_REGISTRY=true

# Rate Limiting
RATE_LIMIT_PER_MINUTE=10
RATE_LIMIT_PER_HOUR=100

# Security
HMAC_TIMESTAMP_TOLERANCE_SECONDS=300
EOF
```

### Running the Backend

```bash
# Development (with auto-reload)
python3 -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload

# Production
python3 -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --workers 4
```

The backend will be available at `http://localhost:8000`

Health check: `curl http://localhost:8000/api/health`

---

## Part 2: Flutter App Setup

### Prerequisites
- Flutter SDK 3.10+
- Android SDK (API level 29+)
- Kotlin 1.7+

### Installation

```bash
cd /home/ubuntu/wisebite_app

# Get dependencies
flutter pub get

# Run the app
flutter run -d android
```

### Configuration

#### 1. Backend URL

Update `lib/services/api_service.dart`:

```dart
// Local development
static const String baseUrl = 'http://10.0.2.2:8000/api';

// Physical device (replace with your machine IP)
// static const String baseUrl = 'http://192.168.x.x:8000/api';

// Production
// static const String baseUrl = 'https://your-backend-domain.com/api';
```

#### 2. Android Permissions

Ensure `android/app/src/main/AndroidManifest.xml` includes:

```xml
<!-- App usage monitoring -->
<uses-permission android:name="android.permission.PACKAGE_USAGE_STATS" />
<uses-permission android:name="android.permission.GET_PACKAGE_SIZE" />

<!-- Camera for product scanning -->
<uses-permission android:name="android.permission.CAMERA" />

<!-- Notifications -->
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
```

#### 3. App Branding

Update `app.config.ts` (if migrating to Expo):
- `appName`: "WiseBite"
- `appSlug`: "wisebite"
- `logoUrl`: URL to your app icon

---

## Part 3: API Integration

### Device Registration Flow

1. **First Launch**: App generates unique device ID and secret
2. **Registration**: Device registers with backend via HMAC authentication
3. **Subsequent Calls**: All API requests signed with HMAC-SHA256

### Request Signing

All API requests include `X-Device-Signature` header:

```
X-Device-Signature: device_id:timestamp:signature
```

Where `signature = HMAC-SHA256(secret, "method|path|body|timestamp")`

### API Endpoints

#### 1. Health Check
```
GET /api/health
Response: {"status":"ok","version":"1.0.0"}
```

#### 2. Device Registration
```
POST /api/device/register
Body: {
  "device_id": "uuid",
  "device_secret": "base64-encoded-secret"
}
Response: {"success":true,"message":"Device registered"}
```

#### 3. Analyze Product
```
POST /api/analyze-product
Body: {
  "image": "base64-encoded-image",
  "context": {
    "allergies": ["peanuts"],
    "dietary_preferences": ["vegetarian"],
    "medical_conditions": ["diabetes"]
  }
}
Response: {
  "product_name": "Organic Granola",
  "ingredients": [
    {
      "name": "Oats",
      "quantity": 100,
      "unit": "g",
      "calories": 389,
      "protein": 17,
      "carbs": 66,
      "fat": 7
    }
  ],
  "total_calories": 389,
  "total_protein": 17,
  "total_carbs": 66,
  "total_fat": 7,
  "warnings": []
}
```

#### 4. Suggest Recipes
```
POST /api/suggest-recipes
Body: {
  "inventory": [
    {
      "name": "Chicken",
      "quantity": 500,
      "unit": "g",
      "calories": 165
    }
  ],
  "meal_type": "lunch",
  "allergies": [],
  "dietary_preferences": ["high-protein"],
  "medical_conditions": [],
  "max_prep_time": 30
}
Response: {
  "recipes": [
    {
      "id": "recipe-1",
      "name": "Grilled Chicken Salad",
      "prep_time": 15,
      "servings": 2,
      "total_calories": 350,
      "protein": 45,
      "carbs": 20,
      "fat": 12,
      "ingredients": [...],
      "instructions": [...],
      "image_url": "https://...",
      "youtube_search_query": "grilled chicken salad recipe",
      "source": "spoonacular"
    }
  ]
}
```

#### 5. Generate Nudges
```
POST /api/generate-nudges
Body: {
  "user_profile": {
    "health_goals": "weight_loss",
    "allergies": [],
    "dietary_preferences": ["low-carb"],
    "medical_conditions": []
  },
  "meal_history": [
    {
      "meal": "breakfast",
      "name": "Eggs and Toast",
      "calories": 400,
      "protein": 15,
      "carbs": 40,
      "fat": 20,
      "timestamp": "2026-02-09T08:00:00Z"
    }
  ],
  "trigger": "manual"
}
Response: {
  "nudges": [
    {
      "id": "nudge-1",
      "text": "Great start! Keep up the healthy eating.",
      "type": "health_reminder",
      "priority": "high"
    }
  ]
}
```

---

## Part 4: App Usage Monitoring

### Android Native Integration

The app monitors food delivery apps using Android's `UsageStatsManager`.

#### Supported Food Delivery Apps
- UberEats (com.ubereats)
- Swiggy (com.swiggy.android)
- Zomato (com.zomato)
- DoorDash (com.doordash.android)
- GrubHub (com.grubhub.android)
- Deliveroo (com.deliveroo.android)
- FoodPanda (com.foodpanda.android)

#### Permissions Required
1. `android.permission.PACKAGE_USAGE_STATS` - To access usage statistics
2. `android.permission.GET_PACKAGE_SIZE` - To get package information

#### User Setup
1. User opens WiseBite app
2. App prompts for "Usage Access" permission
3. User navigates to Settings → Apps → Special app access → Usage access
4. User enables WiseBite
5. App can now detect food delivery apps

#### Implementation
```dart
// Start monitoring
final appMonitoring = AppMonitoringService.instance;
await appMonitoring.startMonitoring();

// Check permissions
final hasPermission = await appMonitoring.hasUsageStatsPermission();
if (!hasPermission) {
  await appMonitoring.requestUsageStatsPermission();
}

// Stop monitoring
await appMonitoring.stopMonitoring();
```

---

## Part 5: Meal Time Notifications

The app sends notifications at meal times:
- **Breakfast**: 7:00 AM - 9:00 AM
- **Lunch**: 12:00 PM - 2:00 PM
- **Dinner**: 7:00 PM - 9:00 PM

Notifications are shown once per meal time per day.

---

## Part 6: Deployment

### Android APK Build

```bash
cd /home/ubuntu/wisebite_app

# Build APK
flutter build apk --release

# Output: build/app/outputs/flutter-apk/app-release.apk
```

### Backend Deployment Options

#### Option 1: Azure App Service
```bash
# Create resource group
az group create --name wisebite-rg --location eastus

# Create App Service
az appservice plan create --name wisebite-plan --resource-group wisebite-rg --sku B1 --is-linux

# Deploy
az webapp create --resource-group wisebite-rg --plan wisebite-plan --name wisebite-api --runtime "PYTHON|3.11"

# Configure environment variables
az webapp config appsettings set --resource-group wisebite-rg --name wisebite-api --settings GEMINI_API_KEY="..." SPOONACULAR_API_KEY="..."
```

#### Option 2: Railway
```bash
# Install Railway CLI
npm i -g @railway/cli

# Login
railway login

# Deploy
railway init
railway up
```

#### Option 3: Render
1. Push code to GitHub
2. Connect repository to Render
3. Set environment variables
4. Deploy

### Production Checklist

- [ ] Backend deployed and accessible
- [ ] API keys configured securely
- [ ] HTTPS enabled for backend
- [ ] CORS configured correctly
- [ ] Rate limiting enabled
- [ ] Logging configured
- [ ] Error monitoring setup (Sentry, etc.)
- [ ] APK signed and released
- [ ] App tested on multiple Android devices
- [ ] Privacy policy updated
- [ ] Terms of service updated

---

## Part 7: Troubleshooting

### Backend Connection Issues

**Problem**: App can't connect to backend
**Solutions**:
1. Check backend is running: `curl http://localhost:8000/api/health`
2. Verify backend URL in `api_service.dart`
3. Check firewall settings
4. For physical device: use machine IP instead of localhost

### Device Registration Fails

**Problem**: Device registration returns error
**Solutions**:
1. Check backend logs for errors
2. Verify HMAC signing is correct
3. Check device has internet connection
4. Try clearing app data and re-registering

### Product Analysis Fails

**Problem**: Product image analysis returns error
**Solutions**:
1. Check image quality (should be clear product packaging)
2. Verify Gemini API key is valid
3. Check image is not too large (compressed to 60-80%)
4. Check backend has internet for Gemini API calls

### Recipe Suggestions Empty

**Problem**: No recipes returned
**Solutions**:
1. Add ingredients to inventory first
2. Check Spoonacular API key is valid
3. Verify meal type is correct (breakfast/lunch/dinner/quick)
4. Check user profile is complete

### Notifications Not Showing

**Problem**: Nudge notifications not displayed
**Solutions**:
1. Check notification permission is granted
2. Verify notification service is initialized
3. Check Android notification settings
4. Ensure app is in foreground or background service is running

---

## Part 8: Performance Optimization

### Image Compression

Images are compressed 60-80% before sending to backend:
- JPEG quality: 70%
- Max width: 1024px
- Max height: 1024px

### API Caching

Consider caching:
- Recipe suggestions (1 hour)
- Product analysis results (24 hours)
- User profile (until changed)

### Database Optimization

- Index on `meals.loggedAt` for faster queries
- Index on `ingredients.category` for filtering
- Regular database cleanup (delete old meals after 30 days)

---

## Part 9: Security Considerations

### HMAC Authentication
- Device secret stored in secure storage
- Signature includes timestamp (prevents replay attacks)
- Timestamp tolerance: 5 minutes

### Data Privacy
- All PII stored locally on device
- Images not persisted on backend
- No user tracking or analytics

### Secure Storage
- Device ID and secret stored in Flutter Secure Storage
- Encrypted at rest on device
- Cleared on app uninstall

---

## Support & Documentation

- **Backend Docs**: `/home/ubuntu/wisebite-backend/python-backend/README.md`
- **API Spec**: `/home/ubuntu/wisebite_app/API_SPECIFICATION.md`
- **Flutter Docs**: https://flutter.dev/docs
- **Android Docs**: https://developer.android.com/docs

---

## Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0.0 | Feb 2026 | Initial release |

---

**Last Updated**: February 9, 2026
