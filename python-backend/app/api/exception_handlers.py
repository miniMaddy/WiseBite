# Global exception handlers
from fastapi import Request
from fastapi.responses import JSONResponse
from slowapi.errors import RateLimitExceeded
from app.utils.exceptions import WiseBiteError
from app.models.errors import ErrorResponse
from app.utils.logging import get_logger

logger = get_logger(__name__)


async def wisebite_exception_handler(request: Request, exc: WiseBiteError) -> JSONResponse:
    """Handle custom WiseBite exceptions."""
    logger.warning(
        f"WiseBite error: {exc.code} - {exc.message}",
        extra={"code": exc.code, "details": exc.details}
    )
    
    status_code = {
        "INVALID_IMAGE": 400,
        "NO_INGREDIENTS_FOUND": 422,
        "NO_RECIPES_FOUND": 404,
        "RATE_LIMITED": 429,
        "SPOONACULAR_ERROR": 502,
        "MISSING_AUTH": 401,
        "INVALID_SIGNATURE": 401,
        "INVALID_TIMESTAMP": 401,
        "TIMESTAMP_EXPIRED": 401,
        "UNKNOWN_DEVICE": 401,
        "DEVICE_EXISTS": 400,
    }.get(exc.code, 500)
    
    return JSONResponse(
        status_code=status_code,
        content=ErrorResponse(
            error=True,
            code=exc.code,
            message=exc.message,
            details=exc.details
        ).model_dump()
    )


async def rate_limit_exception_handler(request: Request, exc: RateLimitExceeded) -> JSONResponse:
    """Handle rate limit exceeded errors."""
    logger.warning(f"Rate limit exceeded: {exc.detail}")
    
    return JSONResponse(
        status_code=429,
        content=ErrorResponse(
            error=True,
            code="RATE_LIMITED",
            message=str(exc.detail),
            details={"retry_after": 60}
        ).model_dump()
    )


async def generic_exception_handler(request: Request, exc: Exception) -> JSONResponse:
    """Handle unexpected exceptions."""
    logger.exception(f"Unexpected error: {exc}")
    
    return JSONResponse(
        status_code=500,
        content=ErrorResponse(
            error=True,
            code="SERVER_ERROR",
            message="An unexpected error occurred. Please try again.",
            details={}
        ).model_dump()
    )
