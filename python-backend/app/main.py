# FastAPI app factory + lifespan
from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from slowapi import _rate_limit_exceeded_handler
from slowapi.errors import RateLimitExceeded

from app.config import get_settings
from app.api.router import api_router
from app.api.exception_handlers import (
    wisebite_exception_handler,
    rate_limit_exception_handler,
    generic_exception_handler,
)
from app.auth.device_registry import InMemoryDeviceRegistry, AzureTableDeviceRegistry
from app.auth.rate_limiter import limiter
from app.services.gemini_client import GeminiClient
from app.services.spoonacular_client import SpoonacularClient
from app.utils.exceptions import WiseBiteError
from app.utils.logging import setup_logging, get_logger

logger = get_logger(__name__)


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Application lifespan manager."""
    settings = get_settings()
    
    # Setup logging
    setup_logging(level=settings.log_level, use_json=not settings.debug)
    logger.info(f"Starting {settings.app_name} v{settings.app_version}")
    
    # Initialize Gemini client
    if settings.gemini_api_key:
        app.state.gemini_client = GeminiClient(api_key=settings.gemini_api_key)
        logger.info("Gemini client initialized")
    else:
        logger.warning("GEMINI_API_KEY not set - AI features will fail")
        app.state.gemini_client = None
    
    # Initialize Spoonacular client
    if settings.spoonacular_api_key:
        app.state.spoonacular_client = SpoonacularClient(api_key=settings.spoonacular_api_key)
        logger.info("Spoonacular client initialized")
    else:
        logger.warning("SPOONACULAR_API_KEY not set - recipe search will use fallback")
        app.state.spoonacular_client = None
    
    # Initialize device registry
    if settings.use_in_memory_registry or not settings.azure_storage_connection:
        app.state.device_registry = InMemoryDeviceRegistry()
        logger.info("Using in-memory device registry")
    else:
        app.state.device_registry = AzureTableDeviceRegistry(
            connection_string=settings.azure_storage_connection
        )
        logger.info("Using Azure Table Storage device registry")
    
    # Store HMAC tolerance
    app.state.hmac_timestamp_tolerance_ms = settings.hmac_timestamp_tolerance_seconds * 1000
    
    yield
    
    # Cleanup
    logger.info("Shutting down...")
    if hasattr(app.state, "gemini_client") and app.state.gemini_client:
        await app.state.gemini_client.close()
    if hasattr(app.state, "spoonacular_client") and app.state.spoonacular_client:
        await app.state.spoonacular_client.close()


def create_app() -> FastAPI:
    """Create and configure the FastAPI application."""
    settings = get_settings()
    
    app = FastAPI(
        title=settings.app_name,
        version=settings.app_version,
        lifespan=lifespan,
        docs_url="/docs",
        redoc_url="/redoc",
    )
    
    # Add CORS middleware
    app.add_middleware(
        CORSMiddleware,
        allow_origins=["*"],
        allow_methods=["GET", "POST"],
        allow_headers=["*"],
    )
    
    # Add rate limiter state
    app.state.limiter = limiter
    
    # Register exception handlers
    app.add_exception_handler(WiseBiteError, wisebite_exception_handler)
    app.add_exception_handler(RateLimitExceeded, rate_limit_exception_handler)
    app.add_exception_handler(Exception, generic_exception_handler)
    
    # Include API router
    app.include_router(api_router)
    
    return app


# Create app instance
app = create_app()
