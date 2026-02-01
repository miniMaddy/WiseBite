# Shared agent utilities
from typing import Any
import json
from app.utils.logging import get_logger

logger = get_logger(__name__)


def parse_json_response(response: str) -> dict[str, Any]:
    """
    Parse JSON response from LLM, handling common issues.
    
    Args:
        response: Raw response string from LLM
    
    Returns:
        Parsed JSON as dict
    
    Raises:
        ValueError: If JSON parsing fails
    """
    # Try direct parse first
    try:
        return json.loads(response)
    except json.JSONDecodeError:
        pass
    
    # Try to extract JSON from markdown code blocks
    if "```json" in response:
        start = response.find("```json") + 7
        end = response.find("```", start)
        if end > start:
            try:
                return json.loads(response[start:end].strip())
            except json.JSONDecodeError:
                pass
    
    # Try to find JSON object
    if "{" in response:
        start = response.find("{")
        # Find matching closing brace
        depth = 0
        for i, char in enumerate(response[start:], start):
            if char == "{":
                depth += 1
            elif char == "}":
                depth -= 1
                if depth == 0:
                    try:
                        return json.loads(response[start:i+1])
                    except json.JSONDecodeError:
                        break
    
    raise ValueError(f"Could not parse JSON from response: {response[:200]}...")


def safe_get(data: dict, *keys, default=None) -> Any:
    """Safely get nested dictionary values."""
    for key in keys:
        if isinstance(data, dict):
            data = data.get(key, default)
        else:
            return default
    return data
