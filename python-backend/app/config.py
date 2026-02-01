# Pydantic Settings (env vars)
from pydantic_settings import BaseSettings
from functools import lru_cache


class Settings(BaseSettings):
    """
    Application settings loaded from environment variables.
    
    All secrets should be provided via environment variables,
    never hardcoded or committed to version control.
    """
    
    # Application
    app_name: str = "WiseBite API"
    app_version: str = "1.0.0"
    debug: bool = False
    log_level: str = "INFO"
    
    # Server
    host: str = "0.0.0.0"
    port: int = 8000
    
    # Gemini
    gemini_api_key: str = ""
    
    # Spoonacular
    spoonacular_api_key: str = ""
    
    # Opik (optional for dev)
    opik_api_key: str = ""
    opik_enabled: bool = False
    
    # Azure Storage (for device registry)
    azure_storage_connection: str = ""
    use_in_memory_registry: bool = True
    
    # Rate Limiting
    rate_limit_per_minute: int = 10
    rate_limit_per_hour: int = 100
    
    # Security
    hmac_timestamp_tolerance_seconds: int = 300
    
    model_config = {
        "env_file": ".env",
        "case_sensitive": False,
    }


@lru_cache
def get_settings() -> Settings:
    """Cached settings instance."""
    return Settings()
