# POST /api/analyze-product
from fastapi import APIRouter, Depends, Request
from app.models.requests import AnalyzeProductRequest
from app.models.responses import AnalyzeProductResponse
from app.api.dependencies import verify_hmac_dependency
from app.agents.vision_agent import VisionAgent
from app.services.image_processor import decode_and_validate_image
from app.auth.rate_limiter import limiter

router = APIRouter()


@router.post(
    "/analyze-product",
    response_model=AnalyzeProductResponse,
    dependencies=[Depends(verify_hmac_dependency)]
)
@limiter.limit("30/hour")
async def analyze_product(
    request: Request,
    body: AnalyzeProductRequest
) -> AnalyzeProductResponse:
    """
    Analyze a product image to extract ingredients and nutrition.
    
    Flow:
        1. Decode base64 image
        2. Validate image format and size
        3. Invoke Vision Agent (LangGraph)
        4. Return structured nutrition data
    
    Timeout: 15 seconds (client-side)
    
    Errors:
        - INVALID_IMAGE: Image corrupt or wrong format
        - NO_INGREDIENTS_FOUND: Could not identify product
    """
    # Decode and validate image
    image_bytes = decode_and_validate_image(body.image)
    
    # Invoke vision agent
    agent = VisionAgent(request.app.state.gemini_client)
    result = await agent.analyze(
        image_bytes=image_bytes,
        context=body.context.model_dump()
    )
    
    return result
