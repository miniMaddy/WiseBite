# Vision agent tests
import pytest
from unittest.mock import AsyncMock, MagicMock
import json

from app.agents.vision_agent import VisionAgent
from app.services.gemini_client import GeminiClient


class TestVisionAgent:
    """Tests for VisionAgent"""
    
    @pytest.fixture
    def mock_gemini(self):
        """Create mock Gemini client."""
        mock = MagicMock(spec=GeminiClient)
        mock.analyze_image = AsyncMock()
        return mock
    
    @pytest.mark.asyncio
    async def test_analyze_parses_valid_response(self, mock_gemini):
        """Should parse valid Gemini response."""
        mock_response = json.dumps({
            "product_name": "Whole Wheat Bread",
            "ingredients": [
                {"name": "Whole Wheat Flour", "quantity": 100, "unit": "g",
                 "calories": 340, "protein": 13, "carbs": 72, "fat": 2.5}
            ],
            "total_calories": 340,
            "total_protein": 13,
            "total_carbs": 72,
            "total_fat": 2.5,
            "warnings": []
        })
        mock_gemini.analyze_image.return_value = mock_response
        
        agent = VisionAgent(mock_gemini)
        result = await agent.analyze(
            image_bytes=b"fake_image_bytes",
            context={"allergies": [], "dietary_preferences": [], "medical_conditions": []}
        )
        
        assert result.product_name == "Whole Wheat Bread"
        assert len(result.ingredients) == 1
        assert result.total_calories == 340
    
    @pytest.mark.asyncio
    async def test_analyze_handles_warnings(self, mock_gemini):
        """Should include warnings in response."""
        mock_response = json.dumps({
            "product_name": "Peanut Butter",
            "ingredients": [
                {"name": "Peanuts", "quantity": 100, "unit": "g",
                 "calories": 588, "protein": 25, "carbs": 20, "fat": 50}
            ],
            "total_calories": 588,
            "total_protein": 25,
            "total_carbs": 20,
            "total_fat": 50,
            "warnings": ["Contains peanuts - allergen detected"]
        })
        mock_gemini.analyze_image.return_value = mock_response
        
        agent = VisionAgent(mock_gemini)
        result = await agent.analyze(
            image_bytes=b"fake_image_bytes",
            context={"allergies": ["peanuts"], "dietary_preferences": [], "medical_conditions": []}
        )
        
        assert "peanuts" in result.warnings[0].lower()
    
    @pytest.mark.asyncio
    async def test_analyze_retries_on_parse_error(self, mock_gemini):
        """Should retry on JSON parse error (with MAX_RETRIES > 0)."""
        # First call returns invalid JSON, second returns valid
        mock_gemini.analyze_image.side_effect = [
            "invalid json",
            json.dumps({
                "product_name": "Test Product",
                "ingredients": [],
                "total_calories": 100,
                "total_protein": 5,
                "total_carbs": 10,
                "total_fat": 2,
                "warnings": []
            })
        ]
        
        agent = VisionAgent(mock_gemini)
        agent.MAX_RETRIES = 2  # Allow retries for this test
        result = await agent.analyze(
            image_bytes=b"fake_image_bytes",
            context={"allergies": [], "dietary_preferences": [], "medical_conditions": []}
        )
        
        assert result.product_name == "Test Product"
        # Initial call + 1 retry = 2 calls minimum
        assert mock_gemini.analyze_image.call_count >= 2
    
    @pytest.mark.asyncio
    async def test_analyze_fails_after_max_retries(self, mock_gemini):
        """Should fail after max retries exceeded."""
        mock_gemini.analyze_image.return_value = "always invalid json"
        
        agent = VisionAgent(mock_gemini)
        agent.MAX_RETRIES = 2  # Set low retry count for test
        
        with pytest.raises((ValueError, Exception)):  # Accept GraphRecursionError too
            await agent.analyze(
                image_bytes=b"fake_image_bytes",
                context={"allergies": [], "dietary_preferences": [], "medical_conditions": []}
            )


class TestRecipeAgent:
    """Tests for RecipeAgent"""
    
    @pytest.fixture
    def mock_gemini(self):
        mock = MagicMock(spec=GeminiClient)
        mock.generate_text = AsyncMock()
        return mock
    
    @pytest.fixture
    def mock_spoonacular(self):
        from app.services.spoonacular_client import SpoonacularClient
        mock = MagicMock(spec=SpoonacularClient)
        mock.find_recipes_by_ingredients = AsyncMock()
        mock.get_recipe_information_bulk = AsyncMock()
        return mock
    
    @pytest.mark.asyncio
    async def test_suggest_uses_spoonacular_then_gemini(self, mock_gemini, mock_spoonacular):
        """Should fetch from Spoonacular and customize with Gemini."""
        from app.agents.recipe_agent import RecipeAgent
        from app.models.requests import InventoryItem
        
        # Mock Spoonacular
        mock_spoonacular.find_recipes_by_ingredients.return_value = [
            {"id": 1, "title": "Chicken Rice"}
        ]
        mock_spoonacular.get_recipe_information_bulk.return_value = [{
            "id": 1,
            "title": "Chicken Rice",
            "readyInMinutes": 30,
            "servings": 2,
            "extendedIngredients": [{"name": "chicken", "amount": 200, "unit": "g"}],
            "analyzedInstructions": [{"steps": [{"step": "Cook rice"}]}]
        }]
        
        # Mock Gemini customization
        mock_gemini.generate_text.return_value = json.dumps({
            "recipes": [{
                "id": "1",
                "name": "Healthy Chicken Rice",
                "prep_time": 30,
                "servings": 2,
                "total_calories": 400,
                "protein": 35,
                "carbs": 40,
                "fat": 10,
                "ingredients": [{"name": "chicken breast", "quantity": 200, "unit": "g"}],
                "instructions": ["Cook rice", "Add chicken"],
                "youtube_search_query": "healthy chicken rice"
            }]
        })
        
        agent = RecipeAgent(mock_gemini, mock_spoonacular)
        inventory = [InventoryItem(name="chicken", quantity=500, unit="g")]
        
        result = await agent.suggest(inventory=inventory)
        
        assert len(result.recipes) == 1
        assert result.recipes[0].name == "Healthy Chicken Rice"
        mock_spoonacular.find_recipes_by_ingredients.assert_called_once()
        mock_gemini.generate_text.assert_called_once()


class TestNudgeAgent:
    """Tests for NudgeAgent"""
    
    @pytest.fixture
    def mock_gemini(self):
        mock = MagicMock(spec=GeminiClient)
        mock.generate_text = AsyncMock()
        return mock
    
    @pytest.mark.asyncio
    async def test_generate_returns_nudges(self, mock_gemini):
        """Should generate diverse nudges."""
        from app.agents.nudge_agent import NudgeAgent
        
        mock_gemini.generate_text.return_value = json.dumps({
            "nudges": [
                {"id": "n1", "text": "💰 Save money!", "type": "financial_motivation", "priority": "high"},
                {"id": "n2", "text": "🔥 Great streak!", "type": "health_reminder", "priority": "medium"}
            ]
        })
        
        agent = NudgeAgent(mock_gemini)
        result = await agent.generate(
            user_profile={"health_goals": "weight_loss"},
            trigger="food_app_detected"
        )
        
        assert len(result.nudges) == 2
        assert result.nudges[0].type == "financial_motivation"
    
    @pytest.mark.asyncio
    async def test_generate_provides_fallback(self, mock_gemini):
        """Should provide fallback nudge on failure."""
        from app.agents.nudge_agent import NudgeAgent
        
        mock_gemini.generate_text.side_effect = Exception("API Error")
        
        agent = NudgeAgent(mock_gemini)
        result = await agent.generate(
            user_profile={"health_goals": "weight_loss"},
            trigger="manual"
        )
        
        # Should still return at least one fallback nudge
        assert len(result.nudges) >= 1
