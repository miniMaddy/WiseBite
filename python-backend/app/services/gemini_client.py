# Gemini API wrapper
import google.generativeai as genai
from google.generativeai.types import GenerationConfig
import asyncio
from functools import partial
from app.utils.logging import get_logger

logger = get_logger(__name__)


class GeminiClient:
    """
    Async wrapper for Google Gemini API.
    
    Uses Gemini 2.0 Flash Lite for:
        - Vision: Product/food image analysis
        - Text: Recipe generation, nudge creation
    """
    
    MODEL_NAME = "gemini-2.0-flash-lite"
    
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
        logger.info(f"GeminiClient initialized with model {self.MODEL_NAME}")
    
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
        # Gemini expects image as Part object
        image_part = {
            "mime_type": "image/jpeg",
            "data": image_bytes
        }
        
        # Run in thread pool (genai is sync)
        loop = asyncio.get_event_loop()
        response = await loop.run_in_executor(
            None,
            partial(
                self.model.generate_content,
                [prompt, image_part],
                generation_config=GenerationConfig(
                    response_mime_type=response_mime_type
                )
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
        loop = asyncio.get_event_loop()
        response = await loop.run_in_executor(
            None,
            partial(
                self.model.generate_content,
                prompt,
                generation_config=GenerationConfig(
                    response_mime_type=response_mime_type
                )
            )
        )
        
        return response.text
    
    async def close(self):
        """Cleanup resources (no-op for current implementation)."""
        pass
