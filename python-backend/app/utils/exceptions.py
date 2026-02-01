# Custom exception classes


class WiseBiteError(Exception):
    """Base exception for WiseBite backend."""
    
    def __init__(self, code: str, message: str, details: dict = None):
        self.code = code
        self.message = message
        self.details = details or {}
        super().__init__(message)


class InvalidImageError(WiseBiteError):
    """Raised when image validation fails."""
    
    def __init__(self, message: str):
        super().__init__(
            code="INVALID_IMAGE",
            message=message
        )


class NoIngredientsFoundError(WiseBiteError):
    """Raised when no ingredients detected in image."""
    
    def __init__(self):
        super().__init__(
            code="NO_INGREDIENTS_FOUND",
            message="Could not identify any ingredients in the image."
        )


class NoRecipesFoundError(WiseBiteError):
    """Raised when no recipes match constraints."""
    
    def __init__(self, constraints: dict = None):
        super().__init__(
            code="NO_RECIPES_FOUND",
            message="No recipes found matching your constraints.",
            details={"constraints": constraints} if constraints else {}
        )


class RateLimitedError(WiseBiteError):
    """Raised when device exceeds rate limit."""
    
    def __init__(self, retry_after: int):
        super().__init__(
            code="RATE_LIMITED",
            message=f"Too many requests. Retry after {retry_after} seconds.",
            details={"retry_after": retry_after}
        )


class SpoonacularError(WiseBiteError):
    """Raised when Spoonacular API fails."""
    
    def __init__(self, message: str, status_code: int = None):
        super().__init__(
            code="SPOONACULAR_ERROR",
            message=message,
            details={"status_code": status_code} if status_code else {}
        )


class AuthenticationError(WiseBiteError):
    """Raised when authentication fails."""
    
    def __init__(self, code: str, message: str):
        super().__init__(code=code, message=message)
