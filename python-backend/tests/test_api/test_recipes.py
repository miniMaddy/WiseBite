# Recipes endpoint tests
import pytest
from fastapi.testclient import TestClient
from unittest.mock import patch, AsyncMock
import json


class TestSuggestRecipesEndpoint:
    """Tests for POST /api/suggest-recipes"""
    
    def test_recipes_requires_auth(self, client: TestClient):
        """Recipes endpoint should require HMAC authentication."""
        response = client.post(
            "/api/suggest-recipes",
            json={"inventory": [{"name": "chicken", "quantity": 500, "unit": "g"}]}
        )
        
        assert response.status_code == 401
    
    def test_recipes_with_valid_request(
        self, client: TestClient, test_device, auth_headers, sample_inventory
    ):
        """Should return recipes for valid authenticated request."""
        # Register device
        client.post("/api/register-device", json=test_device)
        
        # Mock Spoonacular response
        spoonacular_recipes = [
            {"id": 12345, "title": "Grilled Chicken", "usedIngredients": [], "missedIngredients": []}
        ]
        
        spoonacular_detailed = [{
            "id": 12345,
            "title": "Grilled Chicken",
            "readyInMinutes": 30,
            "servings": 4,
            "image": "http://example.com/image.jpg",
            "extendedIngredients": [
                {"name": "chicken", "amount": 500, "unit": "g"}
            ],
            "analyzedInstructions": [
                {"steps": [{"step": "Grill the chicken"}]}
            ],
            "nutrition": {}
        }]
        
        # Mock Gemini customization response
        gemini_response = json.dumps({
            "recipes": [{
                "id": "12345",
                "name": "Healthy Grilled Chicken",
                "prep_time": 30,
                "servings": 4,
                "total_calories": 350,
                "protein": 40,
                "carbs": 5,
                "fat": 15,
                "ingredients": [{"name": "chicken breast", "quantity": 500, "unit": "g"}],
                "instructions": ["Season chicken", "Grill for 6-7 minutes per side"],
                "image_url": "http://example.com/image.jpg",
                "youtube_search_query": "easy grilled chicken recipe"
            }]
        })
        
        with patch.object(
            client.app.state.spoonacular_client,
            'find_recipes_by_ingredients',
            new_callable=AsyncMock,
            return_value=spoonacular_recipes
        ), patch.object(
            client.app.state.spoonacular_client,
            'get_recipe_information_bulk',
            new_callable=AsyncMock,
            return_value=spoonacular_detailed
        ), patch.object(
            client.app.state.gemini_client,
            'generate_text',
            new_callable=AsyncMock,
            return_value=gemini_response
        ):
            body = json.dumps({
                "inventory": sample_inventory,
                "meal_type": "dinner",
                "allergies": [],
                "dietary_preferences": [],
                "medical_conditions": [],
                "max_prep_time": 60
            })
            headers = auth_headers("/api/suggest-recipes", body)
            
            response = client.post(
                "/api/suggest-recipes",
                content=body,
                headers={**headers, "Content-Type": "application/json"}
            )
            
            assert response.status_code == 200
            data = response.json()
            assert "recipes" in data
            assert len(data["recipes"]) > 0
    
    def test_recipes_validates_inventory(self, client: TestClient, test_device, auth_headers):
        """Should validate inventory items."""
        # Register device
        client.post("/api/register-device", json=test_device)
        
        body = json.dumps({
            "inventory": [{"name": "chicken", "quantity": -5, "unit": "g"}]  # Invalid quantity
        })
        headers = auth_headers("/api/suggest-recipes", body)
        
        response = client.post(
            "/api/suggest-recipes",
            content=body,
            headers={**headers, "Content-Type": "application/json"}
        )
        
        assert response.status_code == 422
    
    def test_recipes_validates_meal_type(self, client: TestClient, test_device, auth_headers):
        """Should validate meal type enum."""
        # Register device
        client.post("/api/register-device", json=test_device)
        
        body = json.dumps({
            "inventory": [{"name": "chicken", "quantity": 500, "unit": "g"}],
            "meal_type": "invalid_meal_type"
        })
        headers = auth_headers("/api/suggest-recipes", body)
        
        response = client.post(
            "/api/suggest-recipes",
            content=body,
            headers={**headers, "Content-Type": "application/json"}
        )
        
        assert response.status_code == 422
