# Shared dependencies (auth, etc.)
from fastapi import Request, Depends
from app.auth.hmac_validator import verify_hmac
from app.auth.rate_limiter import limiter


async def verify_hmac_dependency(request: Request) -> None:
    """FastAPI dependency for HMAC verification."""
    await verify_hmac(request)


def rate_limit_dependency(limit: str = "100/hour"):
    """Create rate limit dependency with custom limit."""
    @limiter.limit(limit)
    async def _rate_limit(request: Request):
        pass
    return _rate_limit
