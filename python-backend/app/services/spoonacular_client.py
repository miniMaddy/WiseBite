# Spoonacular API wrapper
import httpx
from typing import Optional
from app.utils.logging import get_logger
from app.utils.exceptions import SpoonacularError

logger = get_logger(__name__)

SPOONACULAR_BASE_URL = "https://api.spoonacular.com"


class SpoonacularClient:
    """
    Async client for Spoonacular API.
    
    Used for:
        - Finding recipes by ingredients
        - Getting detailed recipe information
        - Nutritional data
    """
    
    def __init__(self, api_key: str):
        self.api_key = api_key
        self._client: Optional[httpx.AsyncClient] = None
        logger.info("SpoonacularClient initialized")
    
    async def _get_client(self) -> httpx.AsyncClient:
        """Get or create HTTP client."""
        if self._client is None:
            self._client = httpx.AsyncClient(
                base_url=SPOONACULAR_BASE_URL,
                timeout=30.0,
            )
        return self._client
    
    async def find_recipes_by_ingredients(
        self,
        ingredients: list[str],
        number: int = 10,
        ranking: int = 1,  # 1 = maximize used ingredients, 2 = minimize missing
        ignore_pantry: bool = True,
    ) -> list[dict]:
        """
        Find recipes based on available ingredients.
        
        Args:
            ingredients: List of ingredient names
            number: Max number of recipes to return
            ranking: Ranking strategy
            ignore_pantry: Ignore common pantry items
        
        Returns:
            List of recipe summaries with id, title, usedIngredients, missedIngredients
        """
        client = await self._get_client()
        
        try:
            response = await client.get(
                "/recipes/findByIngredients",
                params={
                    "apiKey": self.api_key,
                    "ingredients": ",".join(ingredients),
                    "number": number,
                    "ranking": ranking,
                    "ignorePantry": ignore_pantry,
                }
            )
            response.raise_for_status()
            recipes = response.json()
            logger.info(f"Found {len(recipes)} recipes from Spoonacular")
            return recipes
        except httpx.HTTPStatusError as e:
            logger.error(f"Spoonacular API error: {e.response.status_code}")
            raise SpoonacularError(
                f"Failed to fetch recipes: {e.response.text}",
                status_code=e.response.status_code
            )
        except Exception as e:
            logger.error(f"Spoonacular request failed: {e}")
            raise SpoonacularError(f"Request failed: {str(e)}")
    
    async def get_recipe_information(
        self,
        recipe_id: int,
        include_nutrition: bool = True,
    ) -> dict:
        """
        Get detailed recipe information including instructions and nutrition.
        
        Args:
            recipe_id: Spoonacular recipe ID
            include_nutrition: Include nutritional breakdown
        
        Returns:
            Full recipe details
        """
        client = await self._get_client()
        
        try:
            response = await client.get(
                f"/recipes/{recipe_id}/information",
                params={
                    "apiKey": self.api_key,
                    "includeNutrition": include_nutrition,
                }
            )
            response.raise_for_status()
            return response.json()
        except httpx.HTTPStatusError as e:
            logger.error(f"Spoonacular API error for recipe {recipe_id}: {e.response.status_code}")
            raise SpoonacularError(
                f"Failed to fetch recipe {recipe_id}: {e.response.text}",
                status_code=e.response.status_code
            )
        except Exception as e:
            logger.error(f"Spoonacular request failed for recipe {recipe_id}: {e}")
            raise SpoonacularError(f"Request failed: {str(e)}")
    
    async def get_recipe_information_bulk(
        self,
        recipe_ids: list[int],
        include_nutrition: bool = True,
    ) -> list[dict]:
        """
        Get detailed information for multiple recipes.
        
        Args:
            recipe_ids: List of Spoonacular recipe IDs
            include_nutrition: Include nutritional breakdown
        
        Returns:
            List of full recipe details
        """
        client = await self._get_client()
        
        try:
            response = await client.get(
                "/recipes/informationBulk",
                params={
                    "apiKey": self.api_key,
                    "ids": ",".join(str(id) for id in recipe_ids),
                    "includeNutrition": include_nutrition,
                }
            )
            response.raise_for_status()
            return response.json()
        except httpx.HTTPStatusError as e:
            logger.error(f"Spoonacular bulk API error: {e.response.status_code}")
            raise SpoonacularError(
                f"Failed to fetch recipes: {e.response.text}",
                status_code=e.response.status_code
            )
        except Exception as e:
            logger.error(f"Spoonacular bulk request failed: {e}")
            raise SpoonacularError(f"Request failed: {str(e)}")
    
    async def close(self):
        """Close HTTP client."""
        if self._client:
            await self._client.aclose()
            self._client = None
