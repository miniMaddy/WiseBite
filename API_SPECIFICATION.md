# WiseBite API Specification

This document outlines the API endpoints expected by the WiseBite Android app. Your Python backend should implement these endpoints to enable full app functionality.

## Base URL

```
http://your-backend-url.com/api
```

## Authentication

Currently, the app does **not** require authentication. All requests are stateless. Future versions may add user authentication.

---

## Endpoints

### 1. Health Check

**Endpoint:** `GET /api/health`

**Description:** Verify backend is running and healthy.

**Request:**
```
GET /api/health
```

**Response (200 OK):**
```json
{
  "status": "ok",
  "timestamp": "2026-01-20T12:00:00Z"
}
```

---

### 2. Analyze Product

**Endpoint:** `POST /api/analyze-product`

**Description:** Extract ingredients and nutritional information from a product image. The app sends a compressed base64-encoded image of product packaging (showing product name, company, and ingredients).

**Request:**
```json
{
  "image": "base64_encoded_image_string",
  "context": {
    "allergies": ["peanuts", "dairy"],
    "dietary_preferences": ["vegetarian"],
    "medical_conditions": ["diabetes"]
  }
}
```

**Request Parameters:**
- `image` (string, required): Base64-encoded image (compressed to 60-80% of original size)
- `context.allergies` (array): User's allergies for filtering
- `context.dietary_preferences` (array): User's dietary restrictions
- `context.medical_conditions` (array): User's medical conditions for recipe tailoring

**Response (200 OK):**
```json
{
  "product_name": "Whole Wheat Bread",
  "company": "Nature's Harvest",
  "ingredients": [
    {
      "name": "Whole Wheat Flour",
      "quantity": 100,
      "unit": "g",
      "calories": 340,
      "protein": 13.7,
      "carbs": 71.2,
      "fat": 2.4
    },
    {
      "name": "Water",
      "quantity": 250,
      "unit": "ml",
      "calories": 0,
      "protein": 0,
      "carbs": 0,
      "fat": 0
    },
    {
      "name": "Yeast",
      "quantity": 7,
      "unit": "g",
      "calories": 21,
      "protein": 3,
      "carbs": 3,
      "fat": 0.1
    }
  ]
}
```

**Response Parameters:**
- `product_name` (string): Extracted product name
- `company` (string): Brand/company name
- `ingredients` (array): List of ingredients with nutritional data
  - `name` (string): Ingredient name
  - `quantity` (number): Amount per serving/package
  - `unit` (string): Unit of measurement (g, ml, etc.)
  - `calories` (number): Calories per unit
  - `protein` (number): Protein in grams
  - `carbs` (number): Carbohydrates in grams
  - `fat` (number): Fat in grams

**Error Response (400 Bad Request):**
```json
{
  "error": "Could not analyze image",
  "details": "Image quality too low or unreadable"
}
```

---

### 3. Suggest Recipes

**Endpoint:** `POST /api/suggest-recipes`

**Description:** Generate recipe suggestions based on user's inventory, health goals, and medical conditions. Recipes should include total calorie counts.

**Request:**
```json
{
  "inventory": [
    {
      "name": "Chicken Breast",
      "quantity": 500,
      "unit": "g"
    },
    {
      "name": "Broccoli",
      "quantity": 300,
      "unit": "g"
    },
    {
      "name": "Brown Rice",
      "quantity": 200,
      "unit": "g"
    }
  ],
  "meal_type": "lunch",
  "allergies": ["peanuts"],
  "dietary_preferences": ["vegetarian"],
  "medical_conditions": ["diabetes"],
  "max_prep_time": 30
}
```

**Request Parameters:**
- `inventory` (array, required): List of available ingredients
  - `name` (string): Ingredient name
  - `quantity` (number): Available quantity
  - `unit` (string): Unit of measurement
- `meal_type` (string, required): Type of meal - `breakfast`, `lunch`, `dinner`, `snack`, or `all`
- `allergies` (array): User's allergies
- `dietary_preferences` (array): Dietary restrictions
- `medical_conditions` (array): Medical conditions for recipe tailoring
- `max_prep_time` (number, optional): Maximum prep time in minutes

**Response (200 OK):**
```json
{
  "recipes": [
    {
      "id": "recipe_123",
      "name": "Grilled Chicken with Broccoli Rice",
      "description": "A healthy, protein-rich meal perfect for lunch",
      "prep_time": 25,
      "servings": 2,
      "total_calories": 450,
      "protein": 45,
      "carbs": 35,
      "fat": 12,
      "image_url": "https://example.com/recipe-image.jpg",
      "ingredients": [
        {
          "name": "Chicken Breast",
          "quantity": 200,
          "unit": "g"
        },
        {
          "name": "Broccoli",
          "quantity": 150,
          "unit": "g"
        },
        {
          "name": "Brown Rice",
          "quantity": 100,
          "unit": "g"
        }
      ],
      "instructions": [
        "Preheat oven to 200°C",
        "Season chicken with salt and pepper",
        "Grill chicken for 12-15 minutes",
        "Steam broccoli for 5 minutes",
        "Cook rice according to package instructions",
        "Combine all components and serve"
      ],
      "meal_type": "lunch",
      "youtube_search_query": "how to grill chicken breast"
    }
  ]
}
```

**Response Parameters:**
- `recipes` (array): List of suggested recipes
  - `id` (string): Unique recipe ID
  - `name` (string): Recipe name
  - `description` (string): Short description
  - `prep_time` (number): Preparation time in minutes
  - `servings` (number): Number of servings
  - **`total_calories` (number): TOTAL calories for entire recipe** (important for UI display)
  - `protein` (number): Protein per serving in grams
  - `carbs` (number): Carbs per serving in grams
  - `fat` (number): Fat per serving in grams
  - `image_url` (string, optional): URL to recipe image
  - `ingredients` (array): List of ingredients used
  - `instructions` (array): Step-by-step cooking instructions
  - `meal_type` (string): Type of meal
  - `youtube_search_query` (string, optional): Search query for YouTube tutorial

**Error Response (400 Bad Request):**
```json
{
  "error": "No recipes found",
  "details": "Could not generate recipes with given constraints"
}
```

---

### 4. Generate Nudges

**Endpoint:** `POST /api/generate-nudges`

**Description:** Generate personalized nudges/recommendations based on user behavior, meal history, and health goals.

**Request:**
```json
{
  "user_profile": {
    "health_goals": "weight_loss",
    "allergies": ["peanuts"],
    "dietary_preferences": ["vegetarian"],
    "medical_conditions": ["diabetes"]
  },
  "meal_history": [
    {
      "meal": "Pizza",
      "date": "2026-01-20",
      "calories": 800
    },
    {
      "meal": "Salad",
      "date": "2026-01-19",
      "calories": 250
    }
  ],
  "trigger": "food_delivery_app"
}
```

**Request Parameters:**
- `user_profile` (object, required): User's health profile
  - `health_goals` (string): User's primary health goal
  - `allergies` (array): Allergies
  - `dietary_preferences` (array): Dietary restrictions
  - `medical_conditions` (array): Medical conditions
- `meal_history` (array): Recent meal history
  - `meal` (string): Meal name
  - `date` (string): Date in YYYY-MM-DD format
  - `calories` (number): Calories consumed
- `trigger` (string, required): What triggered nudge generation
  - `food_delivery_app`: User opened food delivery app
  - `meal_time`: Scheduled meal time (breakfast, lunch, dinner)
  - `low_activity`: User hasn't logged meals recently

**Response (200 OK):**
```json
{
  "nudges": [
    {
      "id": "nudge_123",
      "text": "You're about to order delivery! We have 3 healthy recipes you can make in 20 minutes with your current ingredients.",
      "type": "financial_motivation",
      "priority": "high"
    },
    {
      "id": "nudge_124",
      "text": "Grilled Chicken with Broccoli is perfect for your diabetes management. Try it today!",
      "type": "recipe_suggestion",
      "priority": "medium"
    }
  ]
}
```

**Response Parameters:**
- `nudges` (array): List of generated nudges
  - `id` (string): Unique nudge ID
  - `text` (string): Nudge message (max 200 characters recommended)
  - `type` (string): Type of nudge
    - `financial_motivation`: Encourage home cooking
    - `recipe_suggestion`: Suggest specific recipes
    - `health_tip`: Health-related advice
    - `habit_reminder`: Reminder to log meals
  - `priority` (string): Priority level - `high`, `medium`, `low`

**Error Response (400 Bad Request):**
```json
{
  "error": "Could not generate nudges",
  "details": "Invalid user profile or meal history"
}
```

---

## Implementation Notes

### Image Compression

The app compresses images to 60-80% of original size before sending. Ensure your backend can handle base64-encoded JPEG images up to 2-3MB.

### Calorie Display

**IMPORTANT:** The `total_calories` field in recipe responses should represent the **total calories for the entire recipe**, not per serving. The app displays this prominently in the UI for quick reference.

### Medical Conditions

Medical conditions should be used to tailor recipes. For example:
- **Diabetes**: Lower sugar, higher fiber recipes
- **Hypertension**: Lower sodium recipes
- **High Cholesterol**: Lower saturated fat recipes
- **Celiac Disease**: Gluten-free recipes

### Nudge Generation

Nudges should be:
- **Personalized**: Based on user's health goals and conditions
- **Contextual**: Triggered by specific events (food app detection, meal times)
- **Actionable**: Provide clear next steps
- **Non-intrusive**: Keep messages concise and friendly

### Error Handling

All error responses should follow this format:
```json
{
  "error": "Error type",
  "details": "Detailed error message",
  "timestamp": "2026-01-20T12:00:00Z"
}
```

Common HTTP status codes:
- `200`: Success
- `400`: Bad request (invalid parameters)
- `401`: Unauthorized (if auth is added later)
- `500`: Server error

---

## Testing the API

You can test the endpoints using curl or Postman:

```bash
# Health check
curl http://localhost:3000/api/health

# Analyze product (with sample image)
curl -X POST http://localhost:3000/api/analyze-product \
  -H "Content-Type: application/json" \
  -d @- << 'EOF'
{
  "image": "base64_image_here",
  "context": {
    "allergies": [],
    "dietary_preferences": [],
    "medical_conditions": []
  }
}
EOF

# Suggest recipes
curl -X POST http://localhost:3000/api/suggest-recipes \
  -H "Content-Type: application/json" \
  -d @- << 'EOF'
{
  "inventory": [{"name": "Chicken", "quantity": 500, "unit": "g"}],
  "meal_type": "lunch",
  "allergies": [],
  "dietary_preferences": [],
  "medical_conditions": []
}
EOF
```

---

## Configuration

Update the API base URL in the app:

**File:** `lib/services/api_service.dart`

```dart
static const String baseUrl = 'http://your-backend-url.com/api';
```

For local development:
```dart
static const String baseUrl = 'http://10.0.2.2:3000/api'; // Android emulator
```

For production:
```dart
static const String baseUrl = 'https://api.wisebite.com/api';
```

---

## Rate Limiting

Recommended rate limits:
- `/analyze-product`: 10 requests per minute per device
- `/suggest-recipes`: 20 requests per minute per device
- `/generate-nudges`: 5 requests per minute per device

---

## Future Enhancements

- User authentication (OAuth, JWT)
- Meal plan generation
- Nutritionist consultation
- Social features (sharing recipes, meal plans)
- Integration with fitness trackers
- Advanced ML-based recipe personalization
