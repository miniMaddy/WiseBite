# LangGraph: Recipe suggestions
from langgraph.graph import StateGraph, END
from typing import TypedDict, Optional
from app.services.gemini_client import GeminiClient
from app.services.spoonacular_client import SpoonacularClient
from app.models.responses import Recipe, RecipeIngredient, SuggestRecipesResponse
from app.agents.base import parse_json_response
from app.utils.logging import get_logger
from app.utils.exceptions import NoRecipesFoundError
import uuid

logger = get_logger(__name__)


class RecipeState(TypedDict):
    """State for recipe suggestion graph."""
    inventory: list[dict]
    meal_type: str
    allergies: list[str]
    dietary_preferences: list[str]
    medical_conditions: list[str]
    max_prep_time: int
    spoonacular_recipes: Optional[list[dict]]
    customized_recipes: Optional[list[dict]]
    final_recipes: Optional[list[Recipe]]
    error: Optional[str]


class RecipeAgent:
    """
    LangGraph agent for generating recipe suggestions.
    
    Uses a hybrid approach:
    1. Spoonacular API - Fetch base recipes by ingredients
    2. Gemini AI - Customize recipes for user preferences
    
    Graph Structure:
        [START] → fetch_from_spoonacular → customize_with_gemini → build_response → [END]
    """
    
    CUSTOMIZATION_PROMPT = """You are a creative chef AI. You have been given recipes from a database.
Your job is to customize these recipes based on the user's specific needs.

Original Recipes:
{recipes_json}

User's Available Ingredients:
{inventory}

User's Constraints:
- Meal type: {meal_type}
- Max prep time: {max_prep_time} minutes
- Allergies to AVOID: {allergies}
- Dietary preferences: {dietary_preferences}
- Medical conditions to consider: {medical_conditions}

For EACH recipe:
1. Substitute any ingredients that conflict with allergies
2. Adjust for dietary preferences (e.g., make vegetarian alternatives)
3. Consider medical conditions (e.g., low sodium for hypertension)
4. Only include ingredients from the user's available inventory when possible
5. Recalculate approximate nutrition after substitutions
6. Add a YouTube search query for finding video tutorials

Return the customized recipes in this JSON format:
{{
    "recipes": [
        {{
            "id": "unique_id",
            "name": "Recipe Name",
            "prep_time": 25,
            "servings": 2,
            "total_calories": 450,
            "protein": 35,
            "carbs": 45,
            "fat": 12,
            "ingredients": [
                {{"name": "Chicken", "quantity": 200, "unit": "g"}}
            ],
            "instructions": ["Step 1...", "Step 2..."],
            "image_url": "original_image_url_or_null",
            "youtube_search_query": "easy grilled chicken recipe"
        }}
    ]
}}

Only return recipes that are safe and practical for this user. If a recipe cannot be safely adapted, exclude it.
"""

    FALLBACK_PROMPT = """You are a creative chef AI. Generate 5 recipes based on available ingredients.

Available Ingredients:
{inventory}

Constraints:
- Meal type: {meal_type}
- Max prep time: {max_prep_time} minutes
- Allergies to AVOID: {allergies}
- Dietary preferences: {dietary_preferences}
- Medical conditions to consider: {medical_conditions}

For each recipe, provide:
1. Name and description
2. Prep time and servings
3. Full nutritional breakdown
4. Step-by-step instructions
5. A YouTube search query to find video tutorials

Respond in this exact JSON format:
{{
    "recipes": [
        {{
            "id": "unique_id",
            "name": "Recipe Name",
            "prep_time": 25,
            "servings": 2,
            "total_calories": 450,
            "protein": 35,
            "carbs": 45,
            "fat": 12,
            "ingredients": [
                {{"name": "Chicken", "quantity": 200, "unit": "g"}}
            ],
            "instructions": ["Step 1...", "Step 2..."],
            "image_url": null,
            "youtube_search_query": "grilled chicken rice recipe easy"
        }}
    ]
}}
"""
    
    def __init__(self, gemini_client: GeminiClient, spoonacular_client: SpoonacularClient):
        self.gemini = gemini_client
        self.spoonacular = spoonacular_client
        self.graph = self._build_graph()
    
    def _build_graph(self) -> StateGraph:
        graph = StateGraph(RecipeState)
        
        graph.add_node("fetch_from_spoonacular", self._fetch_from_spoonacular)
        graph.add_node("customize_with_gemini", self._customize_with_gemini)
        graph.add_node("fallback_generate", self._fallback_generate)
        graph.add_node("build_response", self._build_response)
        
        graph.set_entry_point("fetch_from_spoonacular")
        graph.add_conditional_edges(
            "fetch_from_spoonacular",
            self._check_spoonacular_result,
            {
                "success": "customize_with_gemini",
                "fallback": "fallback_generate"
            }
        )
        graph.add_edge("customize_with_gemini", "build_response")
        graph.add_edge("fallback_generate", "build_response")
        graph.add_edge("build_response", END)
        
        return graph.compile()
    
    async def _fetch_from_spoonacular(self, state: RecipeState) -> dict:
        """Fetch recipes from Spoonacular based on ingredients."""
        ingredient_names = [item["name"] for item in state["inventory"]]
        
        try:
            logger.info(f"Searching Spoonacular with {len(ingredient_names)} ingredients")
            recipes = await self.spoonacular.find_recipes_by_ingredients(
                ingredients=ingredient_names,
                number=10,
            )
            
            if not recipes:
                logger.warning("No recipes found from Spoonacular")
                return {"spoonacular_recipes": []}
            
            # Get detailed info for top recipes
            recipe_ids = [r["id"] for r in recipes[:5]]
            detailed_recipes = await self.spoonacular.get_recipe_information_bulk(
                recipe_ids=recipe_ids,
                include_nutrition=True
            )
            
            logger.info(f"Retrieved {len(detailed_recipes)} detailed recipes from Spoonacular")
            return {"spoonacular_recipes": detailed_recipes}
            
        except Exception as e:
            logger.error(f"Spoonacular error: {e}")
            return {"spoonacular_recipes": [], "error": str(e)}
    
    def _check_spoonacular_result(self, state: RecipeState) -> str:
        """Check if we got recipes from Spoonacular."""
        if state.get("spoonacular_recipes"):
            return "success"
        return "fallback"
    
    async def _customize_with_gemini(self, state: RecipeState) -> dict:
        """Use Gemini to customize Spoonacular recipes."""
        inventory_str = "\n".join(
            f"- {item['name']}: {item['quantity']} {item['unit']}"
            for item in state["inventory"]
        )
        
        # Simplify Spoonacular recipes for prompt
        simplified_recipes = []
        for r in state["spoonacular_recipes"]:
            simplified = {
                "id": str(r.get("id")),
                "name": r.get("title", "Unknown"),
                "prep_time": r.get("readyInMinutes", 30),
                "servings": r.get("servings", 2),
                "image_url": r.get("image"),
                "ingredients": [
                    {"name": ing.get("name", ""), "quantity": ing.get("amount", 0), "unit": ing.get("unit", "g")}
                    for ing in r.get("extendedIngredients", [])
                ],
                "instructions": [
                    step.get("step", "") 
                    for step in (r.get("analyzedInstructions", [{}])[0].get("steps", []) if r.get("analyzedInstructions") else [])
                ],
                "nutrition": r.get("nutrition", {})
            }
            simplified_recipes.append(simplified)
        
        import json
        prompt = self.CUSTOMIZATION_PROMPT.format(
            recipes_json=json.dumps(simplified_recipes, indent=2),
            inventory=inventory_str,
            meal_type=state["meal_type"],
            max_prep_time=state["max_prep_time"],
            allergies=state["allergies"],
            dietary_preferences=state["dietary_preferences"],
            medical_conditions=state["medical_conditions"]
        )
        
        try:
            logger.info("Customizing recipes with Gemini")
            response = await self.gemini.generate_text(
                prompt=prompt,
                response_mime_type="application/json"
            )
            data = parse_json_response(response)
            return {"customized_recipes": data.get("recipes", [])}
        except Exception as e:
            logger.error(f"Gemini customization error: {e}")
            # Use spoonacular recipes as-is
            return {"customized_recipes": simplified_recipes}
    
    async def _fallback_generate(self, state: RecipeState) -> dict:
        """Generate recipes with Gemini when Spoonacular fails."""
        inventory_str = "\n".join(
            f"- {item['name']}: {item['quantity']} {item['unit']}"
            for item in state["inventory"]
        )
        
        prompt = self.FALLBACK_PROMPT.format(
            inventory=inventory_str,
            meal_type=state["meal_type"],
            max_prep_time=state["max_prep_time"],
            allergies=state["allergies"],
            dietary_preferences=state["dietary_preferences"],
            medical_conditions=state["medical_conditions"]
        )
        
        try:
            logger.info("Generating recipes with Gemini (fallback)")
            response = await self.gemini.generate_text(
                prompt=prompt,
                response_mime_type="application/json"
            )
            data = parse_json_response(response)
            return {"customized_recipes": data.get("recipes", [])}
        except Exception as e:
            logger.error(f"Gemini fallback error: {e}")
            return {"error": str(e), "customized_recipes": []}
    
    async def _build_response(self, state: RecipeState) -> dict:
        """Build final recipe response objects."""
        recipes = []
        
        for r in state.get("customized_recipes", []):
            try:
                ingredients = [
                    RecipeIngredient(
                        name=ing.get("name", "Unknown"),
                        quantity=float(ing.get("quantity", 0)),
                        unit=ing.get("unit", "g")
                    )
                    for ing in r.get("ingredients", [])
                ]
                
                recipe = Recipe(
                    id=r.get("id", f"recipe_{uuid.uuid4().hex[:8]}"),
                    name=r.get("name", "Unknown Recipe"),
                    prep_time=int(r.get("prep_time", 30)),
                    servings=int(r.get("servings", 2)),
                    total_calories=float(r.get("total_calories", 0)),
                    protein=float(r.get("protein", 0)),
                    carbs=float(r.get("carbs", 0)),
                    fat=float(r.get("fat", 0)),
                    ingredients=ingredients,
                    instructions=r.get("instructions", []),
                    image_url=r.get("image_url"),
                    youtube_search_query=r.get("youtube_search_query", f"{r.get('name', '')} recipe"),
                    source="spoonacular" if state.get("spoonacular_recipes") else "generated"
                )
                recipes.append(recipe)
            except Exception as e:
                logger.warning(f"Failed to build recipe: {e}")
                continue
        
        # Filter by prep time
        recipes = [r for r in recipes if r.prep_time <= state["max_prep_time"]]
        
        return {"final_recipes": recipes[:5]}
    
    async def suggest(
        self,
        inventory: list[dict],
        meal_type: str = "any",
        allergies: list[str] = None,
        dietary_preferences: list[str] = None,
        medical_conditions: list[str] = None,
        max_prep_time: int = 60
    ) -> SuggestRecipesResponse:
        """Main entry point for recipe suggestions."""
        initial_state = RecipeState(
            inventory=[{"name": i.name, "quantity": i.quantity, "unit": i.unit} for i in inventory],
            meal_type=meal_type,
            allergies=allergies or [],
            dietary_preferences=dietary_preferences or [],
            medical_conditions=medical_conditions or [],
            max_prep_time=max_prep_time,
            spoonacular_recipes=None,
            customized_recipes=None,
            final_recipes=None,
            error=None
        )
        
        result = await self.graph.ainvoke(initial_state)
        
        if not result.get("final_recipes"):
            raise NoRecipesFoundError({"meal_type": meal_type, "max_prep_time": max_prep_time})
        
        return SuggestRecipesResponse(recipes=result["final_recipes"])
