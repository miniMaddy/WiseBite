# Per-device rate limiting
from slowapi import Limiter
from slowapi.util import get_remote_address
from slowapi.errors import RateLimitExceeded
from fastapi import Request
from app.utils.logging import get_logger

logger = get_logger(__name__)


def get_device_id(request: Request) -> str:
    """Extract device_id from request state (set by HMAC validator)."""
    device_id = getattr(request.state, "device_id", None)
    if device_id:
        return device_id
    return get_remote_address(request)


# Rate limiter configuration
limiter = Limiter(
    key_func=get_device_id,
    default_limits=["100/hour", "10/minute"]
)


# Endpoint-specific limits
RATE_LIMITS = {
    "analyze_product": "30/hour",
    "suggest_recipes": "60/hour",
    "generate_nudges": "120/hour",
}


def get_rate_limit_for_endpoint(endpoint_name: str) -> str:
    """Get the rate limit string for a specific endpoint."""
    return RATE_LIMITS.get(endpoint_name, "100/hour")
