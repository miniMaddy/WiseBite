# POST /api/suggest-recipes
from fastapi import APIRouter, Depends, Request
from app.models.requests import SuggestRecipesRequest
from app.models.responses import SuggestRecipesResponse
from app.api.dependencies import verify_hmac_dependency
from app.agents.recipe_agent import RecipeAgent
from app.auth.rate_limiter import limiter

router = APIRouter()


@router.post(
    "/suggest-recipes",
    response_model=SuggestRecipesResponse,
    dependencies=[Depends(verify_hmac_dependency)]
)
@limiter.limit("60/hour")
async def suggest_recipes(
    request: Request,
    body: SuggestRecipesRequest
) -> SuggestRecipesResponse:
    """
    Generate recipe suggestions based on inventory and preferences.
    
    Flow:
        1. Fetch recipes from Spoonacular based on ingredients
        2. Customize with Gemini for user preferences
        3. Filter by dietary restrictions and allergies
        4. Return top 5 recipes with YouTube queries
    
    Timeout: 10 seconds (client-side)
    """
    agent = RecipeAgent(
        gemini_client=request.app.state.gemini_client,
        spoonacular_client=request.app.state.spoonacular_client
    )
    
    result = await agent.suggest(
        inventory=body.inventory,
        meal_type=body.meal_type,
        allergies=body.allergies,
        dietary_preferences=body.dietary_preferences,
        medical_conditions=body.medical_conditions,
        max_prep_time=body.max_prep_time
    )
    
    return result
