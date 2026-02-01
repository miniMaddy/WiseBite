# Pydantic models module
from app.models.requests import (
    UserContext,
    DeviceRegistrationRequest,
    AnalyzeProductRequest,
    InventoryItem,
    SuggestRecipesRequest,
    UserProfile,
    MealHistoryItem,
    GenerateNudgesRequest,
)
from app.models.responses import (
    HealthResponse,
    DeviceRegistrationResponse,
    Ingredient,
    AnalyzeProductResponse,
    RecipeIngredient,
    Recipe,
    SuggestRecipesResponse,
    Nudge,
    GenerateNudgesResponse,
)
from app.models.errors import ErrorCode, ErrorResponse

__all__ = [
    # Requests
    "UserContext",
    "DeviceRegistrationRequest",
    "AnalyzeProductRequest",
    "InventoryItem",
    "SuggestRecipesRequest",
    "UserProfile",
    "MealHistoryItem",
    "GenerateNudgesRequest",
    # Responses
    "HealthResponse",
    "DeviceRegistrationResponse",
    "Ingredient",
    "AnalyzeProductResponse",
    "RecipeIngredient",
    "Recipe",
    "SuggestRecipesResponse",
    "Nudge",
    "GenerateNudgesResponse",
    # Errors
    "ErrorCode",
    "ErrorResponse",
]
