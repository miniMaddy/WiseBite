# LangGraph: Product analysis
from langgraph.graph import StateGraph, END
from typing import TypedDict, Optional
from app.services.gemini_client import GeminiClient
from app.models.responses import AnalyzeProductResponse, Ingredient
from app.agents.base import parse_json_response
from app.utils.logging import get_logger

logger = get_logger(__name__)


class VisionState(TypedDict):
    """State passed through the vision analysis graph."""
    image_bytes: bytes
    context: dict
    raw_analysis: Optional[str]
    parsed_result: Optional[AnalyzeProductResponse]
    error: Optional[str]
    retry_count: int


class VisionAgent:
    """
    LangGraph agent for analyzing product images.
    
    Graph Structure:
        [START] → analyze_image → parse_response → validate_output → [END]
                        ↓                                    ↓
                   [on_error] ←──────────────────────── [retry?]
    """
    
    SYSTEM_PROMPT = """You are a nutrition analysis expert. Analyze the food product image and extract:
1. Product name
2. List of ingredients with estimated quantities
3. Nutritional information per ingredient (calories, protein, carbs, fat)
4. Total nutritional summary

Consider the user's context:
- Allergies: {allergies}
- Dietary preferences: {dietary_preferences}
- Medical conditions: {medical_conditions}

Flag any ingredients that conflict with user's allergies or conditions.

Respond in this exact JSON format:
{{
    "product_name": "string",
    "ingredients": [
        {{
            "name": "string",
            "quantity": number,
            "unit": "g|ml|piece",
            "calories": number,
            "protein": number,
            "carbs": number,
            "fat": number
        }}
    ],
    "total_calories": number,
    "total_protein": number,
    "total_carbs": number,
    "total_fat": number,
    "warnings": ["string"]
}}
"""
    
    MAX_RETRIES = 1  # Reduced from 2 to avoid burning through rate limits
    
    def __init__(self, gemini_client: GeminiClient):
        self.gemini = gemini_client
        self.graph = self._build_graph()
    
    def _build_graph(self) -> StateGraph:
        graph = StateGraph(VisionState)
        
        # Add nodes
        graph.add_node("analyze_image", self._analyze_image)
        graph.add_node("parse_response", self._parse_response)
        graph.add_node("validate_output", self._validate_output)
        graph.add_node("handle_error", self._handle_error)
        
        # Add edges
        graph.set_entry_point("analyze_image")
        graph.add_edge("analyze_image", "parse_response")
        graph.add_conditional_edges(
            "parse_response",
            self._should_retry,
            {
                "continue": "validate_output",
                "retry": "analyze_image",
                "fail": "handle_error"
            }
        )
        graph.add_edge("validate_output", END)
        graph.add_edge("handle_error", END)
        
        return graph.compile()
    
    async def _analyze_image(self, state: VisionState) -> dict:
        """Call Gemini Vision API with the image."""
        prompt = self.SYSTEM_PROMPT.format(
            allergies=state["context"].get("allergies", []),
            dietary_preferences=state["context"].get("dietary_preferences", []),
            medical_conditions=state["context"].get("medical_conditions", [])
        )
        
        try:
            logger.info("Analyzing image with Gemini Vision")
            response = await self.gemini.analyze_image(
                image_bytes=state["image_bytes"],
                prompt=prompt,
                response_mime_type="application/json"
            )
            return {"raw_analysis": response, "error": None}
        except Exception as e:
            logger.error(f"Gemini Vision error: {e}")
            return {"error": str(e), "retry_count": state.get("retry_count", 0) + 1}
    
    async def _parse_response(self, state: VisionState) -> dict:
        """Parse Gemini JSON response into structured output."""
        if state.get("error"):
            return {}
        
        try:
            data = parse_json_response(state["raw_analysis"])
            
            ingredients = [
                Ingredient(
                    name=ing.get("name", "Unknown"),
                    quantity=float(ing.get("quantity", 0)),
                    unit=ing.get("unit", "g"),
                    calories=float(ing.get("calories", 0)),
                    protein=float(ing.get("protein", 0)),
                    carbs=float(ing.get("carbs", 0)),
                    fat=float(ing.get("fat", 0))
                )
                for ing in data.get("ingredients", [])
            ]
            
            result = AnalyzeProductResponse(
                product_name=data.get("product_name", "Unknown Product"),
                ingredients=ingredients,
                total_calories=float(data.get("total_calories", 0)),
                total_protein=float(data.get("total_protein", 0)),
                total_carbs=float(data.get("total_carbs", 0)),
                total_fat=float(data.get("total_fat", 0)),
                warnings=data.get("warnings", [])
            )
            logger.info(f"Parsed product: {result.product_name}")
            return {"parsed_result": result, "error": None}
        except Exception as e:
            logger.warning(f"Parse error: {e}")
            return {"error": f"Parse error: {e}", "retry_count": state.get("retry_count", 0) + 1}
    
    def _should_retry(self, state: VisionState) -> str:
        """Decide whether to retry, continue, or fail."""
        if state.get("parsed_result"):
            return "continue"
        current_count = state.get("retry_count", 0)
        if current_count < self.MAX_RETRIES:
            logger.info(f"Retrying analysis (attempt {current_count + 1})")
            return "retry"
        return "fail"
    
    async def _validate_output(self, state: VisionState) -> dict:
        """Final validation of the parsed result."""
        result = state["parsed_result"]
        if result.total_calories < 0 or result.total_calories > 10000:
            return {"error": "Unrealistic calorie count"}
        return {}
    
    async def _handle_error(self, state: VisionState) -> dict:
        """Convert error to structured error response."""
        return {"error": state.get("error", "Unknown error")}
    
    async def analyze(self, image_bytes: bytes, context: dict) -> AnalyzeProductResponse:
        """Main entry point for product analysis."""
        initial_state = VisionState(
            image_bytes=image_bytes,
            context=context,
            raw_analysis=None,
            parsed_result=None,
            error=None,
            retry_count=0
        )
        
        result = await self.graph.ainvoke(initial_state)
        
        if result.get("error"):
            raise ValueError(result["error"])
        
        return result["parsed_result"]
