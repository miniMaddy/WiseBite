# POST /api/generate-nudges
from fastapi import APIRouter, Depends, Request
from app.models.requests import GenerateNudgesRequest
from app.models.responses import GenerateNudgesResponse
from app.api.dependencies import verify_hmac_dependency
from app.agents.nudge_agent import NudgeAgent
from app.auth.rate_limiter import limiter

router = APIRouter()


@router.post(
    "/generate-nudges",
    response_model=GenerateNudgesResponse,
    dependencies=[Depends(verify_hmac_dependency)]
)
@limiter.limit("120/hour")
async def generate_nudges(
    request: Request,
    body: GenerateNudgesRequest
) -> GenerateNudgesResponse:
    """
    Generate personalized nudges for the user.
    
    Nudge Types:
        - financial_motivation: "Save $X by cooking at home"
        - health_reminder: "You're on a 5-day streak!"
        - recipe_suggestion: "Try this quick recipe"
        - witty: Humorous/sarcastic deterrents
    
    Flow:
        1. Analyze user profile and meal history
        2. Invoke Nudge Agent (LangGraph)
        3. Return 5-10 diverse nudges
    
    Timeout: 10 seconds (client-side)
    """
    agent = NudgeAgent(request.app.state.gemini_client)
    
    result = await agent.generate(
        user_profile=body.user_profile.model_dump(),
        meal_history=[m.model_dump() for m in body.meal_history],
        trigger=body.trigger
    )
    
    return result
