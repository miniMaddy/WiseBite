# WiseBite - AI Health Companion

A privacy-first Flutter Android app that uses AI to help users make healthier food choices through intelligent recipe suggestions, product analysis, and personalized nudges.

## 🎯 Features

### Core Features
- **Product Recognition**: Scan product packaging to extract ingredients and nutrition data
- **Recipe Suggestions**: Get personalized recipes based on your inventory and health goals
- **Meal Tracking**: Log meals and track daily nutrition (calories, protein, carbs, fat)
- **Smart Nudges**: Receive personalized health nudges based on your eating patterns
- **App Usage Monitoring**: Get nudges when you open food delivery apps
- **Meal Time Reminders**: Notifications at breakfast, lunch, and dinner times

### Privacy First
- ✅ All data stored locally on device
- ✅ No user tracking or analytics
- ✅ Images not persisted on backend
- ✅ Medical conditions only used for personalization
- ✅ HMAC-authenticated API calls

### Health Customization
- Health goals (weight loss, muscle gain, maintenance)
- Dietary preferences (vegetarian, vegan, low-carb, etc.)
- Medical conditions (diabetes, hypertension, celiac, etc.)
- Allergies and food restrictions

---

## 🚀 Quick Start

### Prerequisites
- Flutter SDK 3.10+
- Android SDK (API level 29+)
- Python 3.11+ (for backend)

### Installation

```bash
# Clone the repository
git clone https://github.com/miniMaddy/WiseBite.git
cd WiseBite/flutter-app

# Get Flutter dependencies
flutter pub get

# Run on Android device/emulator
flutter run -d android
```

### Backend Setup

```bash
# Navigate to backend
cd ../python-backend

# Install dependencies
pip install -e .

# Create .env file with API keys
cp .env.example .env
# Edit .env with your Gemini and Spoonacular API keys

# Run backend
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

---

## 📱 App Structure

```
lib/
├── main.dart                    # App entry point
├── models/                      # Data models
│   ├── user_profile.dart
│   ├── ingredient.dart
│   ├── recipe.dart
│   ├── meal.dart
│   └── nudge.dart
├── services/                    # Business logic
│   ├── api_service.dart        # Backend communication
│   ├── hmac_service.dart       # Device authentication
│   ├── database_service.dart   # SQLite operations
│   ├── app_monitoring_service.dart  # App usage tracking
│   ├── notification_service.dart    # Local notifications
│   └── meal_logging_service.dart    # Meal logging with nudges
├── providers/                   # State management
│   ├── user_provider.dart
│   ├── inventory_provider.dart
│   ├── recipe_provider.dart
│   ├── meal_history_provider.dart
│   ├── nudge_provider.dart
│   └── device_provider.dart
├── screens/                     # UI screens
│   ├── onboarding/
│   │   ├── welcome_screen.dart
│   │   ├── health_profile_screen.dart
│   │   ├── medical_conditions_screen.dart
│   │   ├── confirmation_screen.dart
│   │   └── device_registration_screen.dart
│   ├── home_screen.dart
│   ├── product_scanning_screen.dart
│   ├── recipe_suggestions_screen.dart
│   ├── recipe_detail_screen.dart
│   └── tabs/
│       ├── home_tab.dart
│       ├── inventory_tab.dart
│       ├── meal_history_tab.dart
│       └── settings_tab.dart
├── widgets/                     # Reusable components
│   └── nudge_card.dart
└── utils/
    └── image_processor.dart    # Image compression
```

---

## 🔌 API Integration

### Endpoints

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/api/health` | GET | Health check |
| `/api/device/register` | POST | Device registration |
| `/api/analyze-product` | POST | Extract ingredients from product image |
| `/api/suggest-recipes` | POST | Get recipe suggestions |
| `/api/generate-nudges` | POST | Generate personalized nudges |

### Authentication

All API requests are signed with HMAC-SHA256:

```
X-Device-Signature: device_id:timestamp:signature
```

### Example Request

```dart
final response = await apiService.analyzeProduct(
  image: base64EncodedImage,
  context: {
    'allergies': ['peanuts'],
    'dietary_preferences': ['vegetarian'],
    'medical_conditions': ['diabetes']
  }
);
```

---

## 🗄️ Database Schema

### Tables

**users**
- id (PK)
- health_goals
- dietary_preferences
- allergies
- medical_conditions
- calorie_target
- created_at

**ingredients**
- id (PK)
- name
- quantity
- unit
- calories
- protein
- carbs
- fat
- category
- expiration_date
- created_at

**recipes**
- id (PK)
- name
- prep_time
- servings
- total_calories
- protein
- carbs
- fat
- ingredients (JSON)
- instructions (JSON)
- image_url
- youtube_search_query
- source
- created_at

**meals**
- id (PK)
- name
- meal_type
- calories
- protein
- carbs
- fat
- recipe_id (FK)
- logged_at

**nudges**
- id (PK)
- text
- type
- priority
- trigger
- created_at
- shown_at

---

## 🔐 Security

### HMAC Authentication
- Device ID: UUID v4 (unique per device)
- Device Secret: 32 random bytes (base64 encoded)
- Stored in: Flutter Secure Storage (encrypted)
- Signature includes: timestamp (prevents replay attacks)

### Data Privacy
- All PII stored locally
- Images not persisted on backend
- No user tracking
- Secure storage for credentials

### Permissions
- Camera: Product scanning
- Storage: Image access
- Notifications: Nudge delivery
- Usage Stats: App monitoring (Android 10+)

---

## 📊 State Management

Uses **Provider** pattern with **ChangeNotifier**:

```dart
// User profile
final userProvider = context.read<UserProvider>();
final profile = userProvider.userProfile;

// Inventory
final inventoryProvider = context.read<InventoryProvider>();
final ingredients = inventoryProvider.ingredients;

// Meal history
final mealProvider = context.read<MealHistoryProvider>();
final todaysMeals = mealProvider.getTodaysMeals();
```

---

## 🎨 UI/UX

### Design System
- **Color Scheme**: Green (#10B981) for health/positive actions
- **Typography**: Material Design 3
- **Layout**: Material Design 3 components
- **Responsive**: Optimized for portrait orientation

### Key Screens

1. **Onboarding**: Welcome → Health Profile → Medical Conditions → Confirmation
2. **Home**: Quick actions, suggested recipes, daily summary
3. **Inventory**: Add/manage ingredients, scan products
4. **Recipes**: Browse suggestions, view details, log meals
5. **Meal History**: Daily tracking, nutrition summary
6. **Settings**: Profile management, preferences, data management

---

## 🧪 Testing

See [TESTING_GUIDE.md](TESTING_GUIDE.md) for comprehensive testing scenarios.

### Quick Test
```bash
# Run tests
flutter test

# Test specific file
flutter test test/services/api_service_test.dart

# Run with coverage
flutter test --coverage
```

---

## 📚 Documentation

- **[INTEGRATION_GUIDE.md](INTEGRATION_GUIDE.md)** - Backend setup, deployment, troubleshooting
- **[TESTING_GUIDE.md](TESTING_GUIDE.md)** - Test scenarios, performance tests, security tests
- **[API_SPECIFICATION.md](API_SPECIFICATION.md)** - Complete API documentation
- **[design.md](design.md)** - UI/UX design specifications

---

## 🚢 Deployment

### Android APK Build
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

### Backend Deployment
- Azure App Service
- Railway
- Render
- AWS Lambda

See [INTEGRATION_GUIDE.md](INTEGRATION_GUIDE.md) for detailed deployment instructions.

---

## 🐛 Known Issues

| Issue | Workaround |
|-------|-----------|
| Image analysis timeout | Ensure clear product packaging |
| No recipes found | Add common ingredients (chicken, rice, etc.) |
| Nudge notifications not showing | Grant notification permission |
| App usage monitoring not working | Grant usage stats permission in Settings |

---

## 🤝 Contributing

1. Create a feature branch
2. Make your changes
3. Test thoroughly
4. Submit a pull request

---

## 📝 License

This project is part of a hackathon submission.

---

## 📞 Support

For issues or questions:
1. Check [TROUBLESHOOTING.md](INTEGRATION_GUIDE.md#part-7-troubleshooting)
2. Review [TESTING_GUIDE.md](TESTING_GUIDE.md)
3. Check backend logs
4. Enable debug logging in app

---

## 🎯 Roadmap

### v1.0 (Current)
- ✅ Product scanning and analysis
- ✅ Recipe suggestions
- ✅ Meal tracking
- ✅ Nudge generation
- ✅ App usage monitoring

### v2.0 (Future)
- [ ] Video ingredient capture
- [ ] Real-time recipe generation with caching
- [ ] YouTube API integration
- [ ] Google Workspace integration
- [ ] Voice commands
- [ ] ML-based calorie counter
- [ ] Social sharing
- [ ] Meal planning
- [ ] Grocery list integration
- [ ] Wearable integration

---

## 📊 Tech Stack

| Component | Technology |
|-----------|-----------|
| Frontend | Flutter 3.10+ |
| Backend | Python FastAPI |
| Database | SQLite (local), PostgreSQL (backend) |
| AI/ML | Google Gemini, Spoonacular API |
| Authentication | HMAC-SHA256 |
| Storage | Flutter Secure Storage |
| State Management | Provider |
| Notifications | Local Notifications |
| Image Processing | image package |

---

## 👥 Team

- **Frontend**: Flutter development
- **Backend**: Python FastAPI, AI integration
- **Design**: UI/UX, Material Design 3

---

**Last Updated**: February 9, 2026

**Version**: 1.0.0

---

## Quick Links

- [Backend Repository](https://github.com/miniMaddy/WiseBite)
- [Flutter Documentation](https://flutter.dev)
- [Android Documentation](https://developer.android.com)
- [FastAPI Documentation](https://fastapi.tiangolo.com)
