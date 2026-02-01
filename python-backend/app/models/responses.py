# Pydantic response schemas
from pydantic import BaseModel, Field
from typing import Optional


class HealthResponse(BaseModel):
    """Health check response."""
    status: str = Field(..., examples=["ok"])
    version: str = Field(..., examples=["1.0.0"])


class DeviceRegistrationResponse(BaseModel):
    """Device registration response."""
    success: bool
    message: str


class Ingredient(BaseModel):
    """Single ingredient with nutrition info."""
    name: str
    quantity: float
    unit: str
    calories: float
    protein: float
    carbs: float
    fat: float


class AnalyzeProductResponse(BaseModel):
    """Product analysis response."""
    product_name: str
    ingredients: list[Ingredient]
    total_calories: float
    total_protein: float
    total_carbs: float
    total_fat: float
    warnings: list[str] = Field(default_factory=list)


class RecipeIngredient(BaseModel):
    """Ingredient needed for a recipe."""
    name: str
    quantity: float
    unit: str


class Recipe(BaseModel):
    """Single recipe suggestion."""
    id: str
    name: str
    prep_time: int
    servings: int
    total_calories: float
    protein: float
    carbs: float
    fat: float
    ingredients: list[RecipeIngredient]
    instructions: list[str]
    image_url: Optional[str] = None
    youtube_search_query: str
    source: str = Field(default="spoonacular", description="Recipe source: spoonacular or generated")


class SuggestRecipesResponse(BaseModel):
    """Recipe suggestions response."""
    recipes: list[Recipe]


class Nudge(BaseModel):
    """Single motivational nudge."""
    id: str
    text: str
    type: str = Field(..., pattern=r"^(financial_motivation|health_reminder|recipe_suggestion|witty)$")
    priority: str = Field(..., pattern=r"^(high|medium|low)$")


class GenerateNudgesResponse(BaseModel):
    """Nudge generation response."""
    nudges: list[Nudge]
