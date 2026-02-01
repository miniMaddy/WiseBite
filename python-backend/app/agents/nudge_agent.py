# LangGraph: Nudge generation
from langgraph.graph import StateGraph, END
from typing import TypedDict, Optional
from app.services.gemini_client import GeminiClient
from app.models.responses import Nudge, GenerateNudgesResponse
from app.agents.base import parse_json_response
from app.utils.logging import get_logger
import uuid

logger = get_logger(__name__)


class NudgeState(TypedDict):
    """State for nudge generation graph."""
    user_profile: dict
    meal_history: list[dict]
    trigger: str
    raw_nudges: Optional[list[dict]]
    final_nudges: Optional[list[Nudge]]
    error: Optional[str]


class NudgeAgent:
    """
    LangGraph agent for generating personalized nudges.
    
    Nudge Types:
        - financial_motivation: Money-saving messages
        - health_reminder: Streak/progress messages
        - recipe_suggestion: Quick recipe ideas
        - witty: Humorous deterrents
    """
    
    SYSTEM_PROMPT = """You are a witty, supportive health coach. Generate 5-10 personalized nudges.

User Profile:
- Health goals: {health_goals}
- Allergies: {allergies}
- Dietary preferences: {dietary_preferences}
- Medical conditions: {medical_conditions}

Recent Meal History:
{meal_history}

Trigger Context: {trigger}

Generate diverse nudges that:
1. Discourage food delivery (if trigger is food_app_detected)
2. Celebrate progress and streaks
3. Suggest quick healthy alternatives
4. Include financial savings estimates (average food delivery = $20)
5. Be encouraging, not preachy

Use emojis for visual appeal. Mix serious and witty tones.

Trigger-specific guidance:
- food_app_detected: Focus on deterring food delivery with savings, health benefits, or humor
- scheduled: Daily motivation, streak tracking, meal planning reminders
- manual: General encouragement and tips
- unlock: Quick, attention-grabbing motivation

Respond in JSON:
{{
    "nudges": [
        {{
            "id": "nudge_1",
            "text": "💰 You've saved $60 this week by cooking at home!",
            "type": "financial_motivation",
            "priority": "high"
        }},
        {{
            "id": "nudge_2", 
            "text": "🔥 5-day cooking streak! Your wallet and waistline thank you.",
            "type": "health_reminder",
            "priority": "high"
        }},
        {{
            "id": "nudge_3",
            "text": "🍳 15-minute omelette > 45-minute delivery wait. Just saying.",
            "type": "witty",
            "priority": "medium"
        }}
    ]
}}

Type must be one of: financial_motivation, health_reminder, recipe_suggestion, witty
Priority must be one of: high, medium, low
"""
    
    def __init__(self, gemini_client: GeminiClient):
        self.gemini = gemini_client
        self.graph = self._build_graph()
    
    def _build_graph(self) -> StateGraph:
        graph = StateGraph(NudgeState)
        
        graph.add_node("generate_nudges", self._generate_nudges)
        graph.add_node("validate_and_assign_ids", self._validate_and_assign_ids)
        
        graph.set_entry_point("generate_nudges")
        graph.add_edge("generate_nudges", "validate_and_assign_ids")
        graph.add_edge("validate_and_assign_ids", END)
        
        return graph.compile()
    
    async def _generate_nudges(self, state: NudgeState) -> dict:
        """Generate nudges using Gemini."""
        meal_history_str = "\n".join(
            f"- {m['meal']} on {m['date']}: {m['calories']} cal"
            for m in state["meal_history"][-7:]
        ) if state["meal_history"] else "No recent meals logged"
        
        prompt = self.SYSTEM_PROMPT.format(
            health_goals=state["user_profile"].get("health_goals", "general wellness"),
            allergies=state["user_profile"].get("allergies", []),
            dietary_preferences=state["user_profile"].get("dietary_preferences", []),
            medical_conditions=state["user_profile"].get("medical_conditions", []),
            meal_history=meal_history_str,
            trigger=state["trigger"]
        )
        
        try:
            logger.info(f"Generating nudges for trigger: {state['trigger']}")
            response = await self.gemini.generate_text(
                prompt=prompt,
                response_mime_type="application/json"
            )
            data = parse_json_response(response)
            return {"raw_nudges": data.get("nudges", [])}
        except Exception as e:
            logger.error(f"Nudge generation error: {e}")
            return {"error": str(e), "raw_nudges": []}
    
    async def _validate_and_assign_ids(self, state: NudgeState) -> dict:
        """Validate nudges and ensure unique IDs."""
        valid_types = {"financial_motivation", "health_reminder", "recipe_suggestion", "witty"}
        valid_priorities = {"high", "medium", "low"}
        
        nudges = []
        for raw in state.get("raw_nudges", []):
            try:
                nudge_type = raw.get("type", "witty")
                if nudge_type not in valid_types:
                    nudge_type = "witty"
                
                priority = raw.get("priority", "medium")
                if priority not in valid_priorities:
                    priority = "medium"
                
                nudge = Nudge(
                    id=raw.get("id") or f"nudge_{uuid.uuid4().hex[:8]}",
                    text=raw.get("text", ""),
                    type=nudge_type,
                    priority=priority
                )
                
                if nudge.text:
                    nudges.append(nudge)
            except Exception as e:
                logger.warning(f"Failed to validate nudge: {e}")
                continue
        
        logger.info(f"Generated {len(nudges)} valid nudges")
        return {"final_nudges": nudges}
    
    async def generate(
        self,
        user_profile: dict,
        meal_history: list[dict] = None,
        trigger: str = "manual"
    ) -> GenerateNudgesResponse:
        """Main entry point for nudge generation."""
        initial_state = NudgeState(
            user_profile=user_profile,
            meal_history=meal_history or [],
            trigger=trigger,
            raw_nudges=None,
            final_nudges=None,
            error=None
        )
        
        result = await self.graph.ainvoke(initial_state)
        
        nudges = result.get("final_nudges", [])
        
        # Fallback nudges if generation failed
        if not nudges:
            nudges = [
                Nudge(
                    id=f"nudge_{uuid.uuid4().hex[:8]}",
                    text="🏠 Cooking at home is always a win for your health and wallet!",
                    type="financial_motivation",
                    priority="medium"
                )
            ]
        
        return GenerateNudgesResponse(nudges=nudges)
