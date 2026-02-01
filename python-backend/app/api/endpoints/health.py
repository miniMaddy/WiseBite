# GET /api/health
from fastapi import APIRouter
from app.models.responses import HealthResponse
from app.config import get_settings

router = APIRouter()


@router.get("/health", response_model=HealthResponse)
async def health_check() -> HealthResponse:
    """
    Health check endpoint for load balancer probes.
    
    Returns:
        status: "ok" if service is healthy
        version: Current API version
    """
    settings = get_settings()
    return HealthResponse(status="ok", version=settings.app_version)
