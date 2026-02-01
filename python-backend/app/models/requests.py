# Pydantic request schemas
from pydantic import BaseModel, Field, field_validator
from typing import Optional
import base64
import re


class UserContext(BaseModel):
    """User health context for personalization."""
    allergies: list[str] = Field(default_factory=list, examples=[["peanuts", "dairy"]])
    dietary_preferences: list[str] = Field(default_factory=list, examples=[["vegetarian"]])
    medical_conditions: list[str] = Field(default_factory=list, examples=[["diabetes"]])


class DeviceRegistrationRequest(BaseModel):
    """Request body for device registration."""
    device_id: str = Field(
        ..., 
        pattern=r"^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$"
    )
    device_secret: str = Field(..., min_length=32, max_length=64)
    
    @field_validator("device_secret")
    @classmethod
    def validate_base64(cls, v: str) -> str:
        try:
            base64.b64decode(v)
            return v
        except Exception:
            raise ValueError("device_secret must be valid base64")


class AnalyzeProductRequest(BaseModel):
    """Request body for product analysis."""
    image: str = Field(..., description="Base64-encoded JPEG image")
    context: UserContext = Field(default_factory=UserContext)
    
    @field_validator("image")
    @classmethod
    def validate_image_size(cls, v: str) -> str:
        # Estimate decoded size (base64 is ~4/3 of original)
        estimated_size = len(v) * 3 / 4
        if estimated_size > 700_000:  # ~700KB limit
            raise ValueError("Image too large. Max 500KB after compression.")
        return v


class InventoryItem(BaseModel):
    """Single item in user's inventory."""
    name: str = Field(..., min_length=1, max_length=100)
    quantity: float = Field(..., gt=0)
    unit: str = Field(..., pattern=r"^(g|kg|ml|l|piece|cup|tbsp|tsp)$")


class SuggestRecipesRequest(BaseModel):
    """Request body for recipe suggestions."""
    inventory: list[InventoryItem] = Field(..., min_length=1, max_length=50)
    meal_type: str = Field(default="any", pattern=r"^(breakfast|lunch|dinner|snack|any)$")
    allergies: list[str] = Field(default_factory=list)
    dietary_preferences: list[str] = Field(default_factory=list)
    medical_conditions: list[str] = Field(default_factory=list)
    max_prep_time: int = Field(default=60, ge=5, le=180)


class UserProfile(BaseModel):
    """User profile for nudge personalization."""
    health_goals: str = Field(default="general_wellness")
    allergies: list[str] = Field(default_factory=list)
    dietary_preferences: list[str] = Field(default_factory=list)
    medical_conditions: list[str] = Field(default_factory=list)


class MealHistoryItem(BaseModel):
    """Single meal in history."""
    meal: str = Field(..., pattern=r"^(breakfast|lunch|dinner|snack)$")
    date: str = Field(..., pattern=r"^\d{4}-\d{2}-\d{2}$")
    calories: int = Field(..., ge=0)


class GenerateNudgesRequest(BaseModel):
    """Request body for nudge generation."""
    user_profile: UserProfile
    meal_history: list[MealHistoryItem] = Field(default_factory=list, max_length=100)
    trigger: str = Field(
        default="manual",
        pattern=r"^(food_app_detected|scheduled|manual|unlock)$"
    )
