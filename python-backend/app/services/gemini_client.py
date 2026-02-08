# Gemini API wrapper
import google.generativeai as genai
from google.generativeai.types import GenerationConfig
import asyncio
from functools import partial
from app.utils.logging import get_logger
import time

logger = get_logger(__name__)


class GeminiClient:
    """
    Async wrapper for Google Gemini API.
    
    Uses Gemini 2.5 Flash Lite for:
        - Vision: Product/food image analysis
        - Text: Recipe generation, nudge creation
    
    Rate limiting: 10 RPM max (leaving buffer for 15 RPM limit)
    """
    
    MODEL_NAME = "gemini-2.5-flash-lite"
    
    # Rate limiting: minimum seconds between requests
    MIN_REQUEST_INTERVAL = 6.0  # 10 requests per minute max
    
    def __init__(self, api_key: str):
        genai.configure(api_key=api_key)
        self.model = genai.GenerativeModel(
            model_name=self.MODEL_NAME,
            generation_config=GenerationConfig(
                temperature=0.7,
                top_p=0.95,
                max_output_tokens=8192,
            )
        )
        self._last_request_time = 0.0
        self._lock = asyncio.Lock()
        logger.info(f"GeminiClient initialized with model {self.MODEL_NAME}")
    
    async def _wait_for_rate_limit(self):
        """Ensure minimum interval between requests."""
        async with self._lock:
            now = time.time()
            elapsed = now - self._last_request_time
            if elapsed < self.MIN_REQUEST_INTERVAL:
                wait_time = self.MIN_REQUEST_INTERVAL - elapsed
                logger.debug(f"Rate limiting: waiting {wait_time:.1f}s")
                await asyncio.sleep(wait_time)
            self._last_request_time = time.time()
    
    async def _execute_with_backoff(self, func, *args, max_retries=3, **kwargs):
        """Execute function with exponential backoff on failure."""
        last_error = None
        for attempt in range(max_retries):
            try:
                await self._wait_for_rate_limit()
                loop = asyncio.get_event_loop()
                response = await loop.run_in_executor(None, partial(func, *args, **kwargs))
                return response
            except Exception as e:
                last_error = e
                error_str = str(e)
                
                # Don't retry on 404 (model not found)
                if "404" in error_str:
                    raise
                
                # Exponential backoff: 2s, 4s, 8s
                if attempt < max_retries - 1:
                    backoff = 2 ** (attempt + 1)
                    logger.warning(f"Gemini API error (attempt {attempt + 1}), retrying in {backoff}s: {e}")
                    await asyncio.sleep(backoff)
        
        raise last_error
    
    async def analyze_image(
        self,
        image_bytes: bytes,
        prompt: str,
        response_mime_type: str = "application/json"
    ) -> str:
        """
        Analyze an image with vision capabilities.
        
        Args:
            image_bytes: Raw image bytes (JPEG)
            prompt: System prompt for analysis
            response_mime_type: Expected response format
        
        Returns:
            Raw text response from Gemini
        """
        image_part = {
            "mime_type": "image/jpeg",
            "data": image_bytes
        }
        
        response = await self._execute_with_backoff(
            self.model.generate_content,
            [prompt, image_part],
            generation_config=GenerationConfig(
                response_mime_type=response_mime_type
            )
        )
        
        return response.text
    
    async def generate_text(
        self,
        prompt: str,
        response_mime_type: str = "application/json"
    ) -> str:
        """
        Generate text without image input.
        
        Args:
            prompt: Full prompt with instructions
            response_mime_type: Expected response format
        
        Returns:
            Raw text response from Gemini
        """
        response = await self._execute_with_backoff(
            self.model.generate_content,
            prompt,
            generation_config=GenerationConfig(
                response_mime_type=response_mime_type
            )
        )
        
        return response.text
    
    async def close(self):
        """Cleanup resources (no-op for current implementation)."""
        pass
