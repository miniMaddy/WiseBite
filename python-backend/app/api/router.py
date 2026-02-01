# Main API router
from fastapi import APIRouter
from app.api.endpoints import health, device, analyze, recipes, nudges

api_router = APIRouter(prefix="/api")

# Include all endpoint routers
api_router.include_router(health.router, tags=["Health"])
api_router.include_router(device.router, tags=["Device"])
api_router.include_router(analyze.router, tags=["Analysis"])
api_router.include_router(recipes.router, tags=["Recipes"])
api_router.include_router(nudges.router, tags=["Nudges"])
