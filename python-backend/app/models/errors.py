# Error response schemas
from pydantic import BaseModel
from typing import Optional, Any
from enum import Enum


class ErrorCode(str, Enum):
    INVALID_IMAGE = "INVALID_IMAGE"
    NO_INGREDIENTS_FOUND = "NO_INGREDIENTS_FOUND"
    NO_RECIPES_FOUND = "NO_RECIPES_FOUND"
    RATE_LIMITED = "RATE_LIMITED"
    SERVER_ERROR = "SERVER_ERROR"
    MISSING_AUTH = "MISSING_AUTH"
    INVALID_SIGNATURE = "INVALID_SIGNATURE"
    INVALID_TIMESTAMP = "INVALID_TIMESTAMP"
    TIMESTAMP_EXPIRED = "TIMESTAMP_EXPIRED"
    UNKNOWN_DEVICE = "UNKNOWN_DEVICE"
    DEVICE_EXISTS = "DEVICE_EXISTS"
    SPOONACULAR_ERROR = "SPOONACULAR_ERROR"


class ErrorResponse(BaseModel):
    """Standard error response format."""
    error: bool = True
    code: str
    message: str
    details: Optional[dict[str, Any]] = None
