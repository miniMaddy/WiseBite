# WiseBite - Testing Guide

## Overview

This guide provides comprehensive testing scenarios for the WiseBite app, covering all major features and integration points.

---

## Test Environment Setup

### Prerequisites
- Backend running on `http://localhost:8000`
- Flutter app installed on Android device/emulator
- Test data prepared (product images, recipes)

### Backend Health Check
```bash
curl http://localhost:8000/api/health
# Expected: {"status":"ok","version":"1.0.0"}
```

---

## Test Scenarios

### Phase 1: Device Registration

#### Test 1.1: First Launch Registration
**Steps**:
1. Uninstall app completely
2. Install fresh APK
3. Launch app
4. Observe device registration screen

**Expected Results**:
- [ ] Device registration screen appears
- [ ] Loading indicator shows
- [ ] Device ID generated and stored securely
- [ ] Device secret created (base64 encoded)
- [ ] Registration succeeds within 5 seconds
- [ ] Auto-navigates to onboarding

**Failure Scenarios**:
- [ ] Backend unreachable → Shows error with retry button
- [ ] Network timeout → Shows timeout error
- [ ] Invalid response → Shows parsing error

---

### Phase 2: Onboarding Flow

#### Test 2.1: Complete Onboarding
**Steps**:
1. Fill welcome screen
2. Enter health profile (age, weight, height, goals)
3. Select dietary preferences
4. Select medical conditions
5. Review and confirm

**Expected Results**:
- [ ] All fields validate correctly
- [ ] Data persists across screens
- [ ] Summary shows correct information
- [ ] Onboarding marked complete
- [ ] Auto-navigates to home screen

**Data Validation**:
- [ ] Age: 13-120 years
- [ ] Weight: 20-300 kg
- [ ] Height: 100-250 cm
- [ ] Health goals: weight_loss, muscle_gain, maintenance
- [ ] Medical conditions: diabetes, hypertension, celiac, etc.

---

### Phase 3: Product Scanning

#### Test 3.1: Scan Product Image
**Steps**:
1. Navigate to Inventory tab
2. Tap "Scan Product"
3. Take photo of product packaging
4. Wait for analysis

**Expected Results**:
- [ ] Camera opens correctly
- [ ] Image captured successfully
- [ ] Image compressed (60-80% reduction)
- [ ] Backend receives image
- [ ] Analysis completes in <10 seconds
- [ ] Product name extracted
- [ ] Ingredients list displayed
- [ ] Nutrition data shown

**Test Images**:
- [ ] Cereal box
- [ ] Yogurt container
- [ ] Protein bar
- [ ] Beverage bottle

#### Test 3.2: Add Ingredients to Inventory
**Steps**:
1. Complete product analysis
2. Review extracted ingredients
3. Tap "Add to Inventory"
4. Verify in inventory list

**Expected Results**:
- [ ] All ingredients added
- [ ] Quantities preserved
- [ ] Nutrition data stored
- [ ] Category auto-assigned
- [ ] Expiration date set (7 days)
- [ ] Success notification shown

---

### Phase 4: Recipe Suggestions

#### Test 4.1: Get Recipe Suggestions
**Steps**:
1. Add 3-5 ingredients to inventory
2. Navigate to Home tab
3. Tap "Get Recipe Suggestions"
4. Select meal type (breakfast/lunch/dinner/quick)
5. Wait for results

**Expected Results**:
- [ ] Loading indicator shows
- [ ] Backend called with inventory
- [ ] 3-5 recipes returned
- [ ] Each recipe shows:
  - [ ] Name
  - [ ] Prep time
  - [ ] Servings
  - [ ] **Total calories** (prominent)
  - [ ] Macros (protein, carbs, fat)
  - [ ] Image (if available)

#### Test 4.2: View Recipe Details
**Steps**:
1. Tap on a recipe
2. Scroll through details
3. Review nutrition info
4. Check YouTube link

**Expected Results**:
- [ ] Recipe image displays
- [ ] Full nutrition breakdown shown
- [ ] Ingredients list complete
- [ ] Step-by-step instructions clear
- [ ] YouTube search link works
- [ ] "Log as Meal" button available

#### Test 4.3: Filter by Meal Type
**Steps**:
1. Get suggestions for different meal types
2. Compare results

**Expected Results**:
- [ ] Breakfast recipes: quick, light
- [ ] Lunch recipes: balanced, filling
- [ ] Dinner recipes: substantial, varied
- [ ] Quick recipes: <15 min prep time

---

### Phase 5: Meal Logging

#### Test 5.1: Log Meal from Recipe
**Steps**:
1. View recipe details
2. Tap "Log as Meal"
3. Confirm logging
4. Check meal history

**Expected Results**:
- [ ] Meal added to database
- [ ] Timestamp recorded
- [ ] Nutrition data stored
- [ ] Success notification shown
- [ ] Appears in meal history
- [ ] Nudge generation triggered

#### Test 5.2: View Meal History
**Steps**:
1. Navigate to Meal History tab
2. View today's meals
3. Check daily summary

**Expected Results**:
- [ ] All logged meals displayed
- [ ] Chronological order
- [ ] Daily totals calculated:
  - [ ] Total calories
  - [ ] Total protein
  - [ ] Total carbs
  - [ ] Total fat
- [ ] Meal count shown

---

### Phase 6: Nudge Generation

#### Test 6.1: Nudges After Meal Logging
**Steps**:
1. Log a meal
2. Observe notifications
3. Check nudge content

**Expected Results**:
- [ ] Nudge generated within 2 seconds
- [ ] High-priority nudges show notification
- [ ] Nudge text is relevant
- [ ] Nudge type: health_reminder, recipe_suggestion, etc.

#### Test 6.2: Nudge Types
**Expected Nudges**:
- [ ] Health reminder (based on medical conditions)
- [ ] Recipe suggestion (based on inventory)
- [ ] Motivational message (based on progress)
- [ ] Witty comment (random encouragement)

---

### Phase 7: App Usage Monitoring

#### Test 7.1: Permission Handling
**Steps**:
1. Launch app
2. Check for usage stats permission prompt
3. Grant permission
4. Navigate to Settings → Apps → Special app access → Usage access
5. Enable WiseBite

**Expected Results**:
- [ ] Permission prompt shown
- [ ] Settings link works
- [ ] Permission granted successfully
- [ ] App can detect foreground app

#### Test 7.2: Food App Detection
**Steps**:
1. Grant usage stats permission
2. Open food delivery app (UberEats, Swiggy, etc.)
3. Return to WiseBite
4. Observe notifications

**Expected Results**:
- [ ] Food app detected
- [ ] Nudge generated
- [ ] Notification shown
- [ ] Throttling works (max 1 per 2 hours)

#### Test 7.3: Meal Time Notifications
**Steps**:
1. Set device time to meal time (7:00 AM, 12:00 PM, 7:00 PM)
2. Wait for notification

**Expected Results**:
- [ ] Notification shown at meal time
- [ ] Text: "Time for breakfast/lunch/dinner"
- [ ] Only shown once per meal time
- [ ] Tappable to open recipes

---

### Phase 8: Settings & Profile

#### Test 8.1: Update User Profile
**Steps**:
1. Navigate to Settings tab
2. Edit health profile
3. Change medical conditions
4. Save changes

**Expected Results**:
- [ ] Changes saved locally
- [ ] Changes reflected in suggestions
- [ ] Recipes updated based on new conditions

#### Test 8.2: Clear Data
**Steps**:
1. Tap "Clear All Data"
2. Confirm deletion
3. Check app state

**Expected Results**:
- [ ] All local data deleted
- [ ] Inventory cleared
- [ ] Meal history cleared
- [ ] Device credentials preserved
- [ ] App remains registered

---

## API Integration Tests

### Test A1: Device Registration API
```bash
curl -X POST http://localhost:8000/api/device/register \
  -H "Content-Type: application/json" \
  -H "X-Device-Signature: device_id:timestamp:signature" \
  -d '{
    "device_id": "test-device-123",
    "device_secret": "base64-encoded-secret"
  }'

# Expected: {"success":true,"message":"Device registered"}
```

### Test A2: Product Analysis API
```bash
curl -X POST http://localhost:8000/api/analyze-product \
  -H "Content-Type: application/json" \
  -H "X-Device-Signature: ..." \
  -d '{
    "image": "base64-encoded-image",
    "context": {
      "allergies": [],
      "dietary_preferences": [],
      "medical_conditions": []
    }
  }'

# Expected: Product analysis with ingredients and nutrition
```

### Test A3: Recipe Suggestions API
```bash
curl -X POST http://localhost:8000/api/suggest-recipes \
  -H "Content-Type: application/json" \
  -H "X-Device-Signature: ..." \
  -d '{
    "inventory": [{"name": "Chicken", "quantity": 500, "unit": "g"}],
    "meal_type": "lunch",
    "allergies": [],
    "dietary_preferences": [],
    "medical_conditions": [],
    "max_prep_time": 30
  }'

# Expected: List of 3-5 recipes with calories
```

### Test A4: Nudge Generation API
```bash
curl -X POST http://localhost:8000/api/generate-nudges \
  -H "Content-Type: application/json" \
  -H "X-Device-Signature: ..." \
  -d '{
    "user_profile": {
      "health_goals": "weight_loss",
      "allergies": [],
      "dietary_preferences": [],
      "medical_conditions": []
    },
    "meal_history": [],
    "trigger": "manual"
  }'

# Expected: List of nudges with text and priority
```

---

## Performance Tests

### Test P1: Image Compression
**Objective**: Verify image compression ratio

**Steps**:
1. Capture image (original size: ~5MB)
2. Compress image
3. Check compressed size

**Expected Results**:
- [ ] Compression ratio: 60-80%
- [ ] Compressed size: <1MB
- [ ] Quality acceptable for analysis

### Test P2: API Response Times
**Objective**: Verify API response times

**Expected Times**:
- [ ] Device registration: <2 seconds
- [ ] Product analysis: <10 seconds
- [ ] Recipe suggestions: <5 seconds
- [ ] Nudge generation: <2 seconds

### Test P3: Database Performance
**Objective**: Verify database query performance

**Expected Performance**:
- [ ] Load 100 meals: <500ms
- [ ] Query today's meals: <100ms
- [ ] Add ingredient: <50ms

---

## Error Handling Tests

### Test E1: Network Errors
**Scenarios**:
- [ ] Backend offline → Shows error message
- [ ] Slow network → Shows timeout
- [ ] Invalid response → Shows parsing error
- [ ] 4xx errors → Shows user-friendly message
- [ ] 5xx errors → Shows server error message

### Test E2: Data Validation
**Scenarios**:
- [ ] Invalid image → Shows error
- [ ] Empty inventory → Shows message
- [ ] No recipes found → Shows message
- [ ] Invalid user profile → Shows validation error

### Test E3: Permission Errors
**Scenarios**:
- [ ] Camera permission denied → Shows prompt
- [ ] Storage permission denied → Shows prompt
- [ ] Usage stats permission denied → Shows settings link

---

## Security Tests

### Test S1: HMAC Signature Verification
**Objective**: Verify requests are properly signed

**Steps**:
1. Capture API request
2. Verify signature format
3. Check timestamp

**Expected Results**:
- [ ] All requests signed
- [ ] Signature format correct
- [ ] Timestamp within 5 minutes

### Test S2: Secure Storage
**Objective**: Verify credentials are stored securely

**Steps**:
1. Check device storage
2. Attempt to access credentials
3. Verify encryption

**Expected Results**:
- [ ] Device ID not in SharedPreferences
- [ ] Device secret not in SharedPreferences
- [ ] Stored in secure storage
- [ ] Encrypted at rest

### Test S3: Data Privacy
**Objective**: Verify no PII is sent to backend

**Steps**:
1. Capture all API requests
2. Check request bodies
3. Verify no sensitive data

**Expected Results**:
- [ ] No user names sent
- [ ] No email addresses sent
- [ ] No phone numbers sent
- [ ] Only medical conditions and allergies sent (necessary)

---

## Regression Tests

### Before Each Release
- [ ] Device registration works
- [ ] Onboarding completes
- [ ] Product scanning works
- [ ] Recipe suggestions work
- [ ] Meal logging works
- [ ] Notifications show
- [ ] No crashes on main flows
- [ ] No data loss

---

## Test Data

### Sample Product Images
- Cereal box (Cheerios, Cornflakes)
- Yogurt container (Greek yogurt, regular yogurt)
- Protein bar (various brands)
- Beverage bottle (juice, smoothie)

### Sample Inventory
```json
[
  {"name": "Chicken Breast", "quantity": 500, "unit": "g"},
  {"name": "Broccoli", "quantity": 300, "unit": "g"},
  {"name": "Brown Rice", "quantity": 200, "unit": "g"},
  {"name": "Olive Oil", "quantity": 50, "unit": "ml"},
  {"name": "Garlic", "quantity": 3, "unit": "cloves"}
]
```

### Sample Medical Conditions
- Diabetes
- Hypertension
- Celiac Disease
- Lactose Intolerance
- Nut Allergy

---

## Test Results Template

| Test ID | Test Name | Status | Notes | Date |
|---------|-----------|--------|-------|------|
| 1.1 | First Launch Registration | ✅ PASS | - | 2026-02-09 |
| 2.1 | Complete Onboarding | ✅ PASS | - | 2026-02-09 |
| 3.1 | Scan Product Image | ⏳ IN PROGRESS | - | 2026-02-09 |

---

## Known Issues & Workarounds

### Issue 1: Image Analysis Timeout
**Symptom**: Product analysis takes >15 seconds
**Cause**: Large image size or slow network
**Workaround**: Ensure image is well-lit and clear product packaging

### Issue 2: No Recipes Found
**Symptom**: Recipe suggestions return empty list
**Cause**: Inventory doesn't match Spoonacular database
**Workaround**: Add common ingredients (chicken, rice, vegetables)

### Issue 3: Nudge Notifications Not Showing
**Symptom**: Nudges generated but no notification
**Cause**: Notification permission not granted
**Workaround**: Grant notification permission in Settings

---

## Continuous Testing

### Daily Checks
- [ ] Backend health check
- [ ] Device registration
- [ ] Product scanning
- [ ] Recipe suggestions

### Weekly Checks
- [ ] Full onboarding flow
- [ ] Meal logging
- [ ] Nudge generation
- [ ] App usage monitoring

### Monthly Checks
- [ ] Performance tests
- [ ] Security audit
- [ ] Data privacy review
- [ ] API compatibility

---

**Last Updated**: February 9, 2026
