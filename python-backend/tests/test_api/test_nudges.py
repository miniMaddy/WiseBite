# Nudges endpoint tests
import pytest
from fastapi.testclient import TestClient
from unittest.mock import patch, AsyncMock
import json


class TestGenerateNudgesEndpoint:
    """Tests for POST /api/generate-nudges"""
    
    def test_nudges_requires_auth(self, client: TestClient):
        """Nudges endpoint should require HMAC authentication."""
        response = client.post(
            "/api/generate-nudges",
            json={
                "user_profile": {"health_goals": "weight_loss"},
                "trigger": "manual"
            }
        )
        
        assert response.status_code == 401
    
    def test_nudges_with_valid_request(
        self, client: TestClient, test_device, auth_headers, 
        sample_user_profile, sample_meal_history
    ):
        """Should return nudges for valid authenticated request."""
        # Register device
        client.post("/api/register-device", json=test_device)
        
        # Mock Gemini response
        gemini_response = json.dumps({
            "nudges": [
                {
                    "id": "nudge_1",
                    "text": "💰 Save $20 by cooking tonight!",
                    "type": "financial_motivation",
                    "priority": "high"
                },
                {
                    "id": "nudge_2",
                    "text": "🔥 Keep your healthy streak going!",
                    "type": "health_reminder",
                    "priority": "medium"
                }
            ]
        })
        
        with patch.object(
            client.app.state.gemini_client,
            'generate_text',
            new_callable=AsyncMock,
            return_value=gemini_response
        ):
            body = json.dumps({
                "user_profile": sample_user_profile,
                "meal_history": sample_meal_history,
                "trigger": "food_app_detected"
            })
            headers = auth_headers("/api/generate-nudges", body)
            
            response = client.post(
                "/api/generate-nudges",
                content=body,
                headers={**headers, "Content-Type": "application/json"}
            )
            
            assert response.status_code == 200
            data = response.json()
            assert "nudges" in data
            assert len(data["nudges"]) >= 1
    
    def test_nudges_validates_trigger(self, client: TestClient, test_device, auth_headers):
        """Should validate trigger enum."""
        # Register device
        client.post("/api/register-device", json=test_device)
        
        body = json.dumps({
            "user_profile": {"health_goals": "weight_loss"},
            "trigger": "invalid_trigger"
        })
        headers = auth_headers("/api/generate-nudges", body)
        
        response = client.post(
            "/api/generate-nudges",
            content=body,
            headers={**headers, "Content-Type": "application/json"}
        )
        
        assert response.status_code == 422
    
    def test_nudges_with_empty_meal_history(
        self, client: TestClient, test_device, auth_headers, sample_user_profile
    ):
        """Should handle empty meal history gracefully."""
        # Register device
        client.post("/api/register-device", json=test_device)
        
        # Mock Gemini response
        gemini_response = json.dumps({
            "nudges": [
                {
                    "id": "nudge_1",
                    "text": "🏠 Start your healthy journey today!",
                    "type": "health_reminder",
                    "priority": "high"
                }
            ]
        })
        
        with patch.object(
            client.app.state.gemini_client,
            'generate_text',
            new_callable=AsyncMock,
            return_value=gemini_response
        ):
            body = json.dumps({
                "user_profile": sample_user_profile,
                "meal_history": [],
                "trigger": "manual"
            })
            headers = auth_headers("/api/generate-nudges", body)
            
            response = client.post(
                "/api/generate-nudges",
                content=body,
                headers={**headers, "Content-Type": "application/json"}
            )
            
            assert response.status_code == 200
            data = response.json()
            assert "nudges" in data
