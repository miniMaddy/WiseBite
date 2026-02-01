# Analyze product endpoint tests
import pytest
from fastapi.testclient import TestClient
from unittest.mock import patch, AsyncMock
import json


class TestAnalyzeProductEndpoint:
    """Tests for POST /api/analyze-product"""
    
    def test_analyze_requires_auth(self, client: TestClient):
        """Analyze endpoint should require HMAC authentication."""
        response = client.post(
            "/api/analyze-product",
            json={"image": "base64string"}
        )
        
        assert response.status_code == 401
        data = response.json()
        assert data["detail"]["code"] == "MISSING_AUTH"
    
    def test_analyze_rejects_unregistered_device(
        self, client: TestClient, test_device, auth_headers
    ):
        """Should reject requests from unregistered devices."""
        body = json.dumps({"image": "base64string"})
        headers = auth_headers("/api/analyze-product", body)
        
        response = client.post(
            "/api/analyze-product",
            content=body,
            headers={**headers, "Content-Type": "application/json"}
        )
        
        assert response.status_code == 401
        data = response.json()
        assert data["detail"]["code"] == "UNKNOWN_DEVICE"
    
    def test_analyze_with_registered_device(
        self, client: TestClient, test_device, auth_headers, sample_image_base64
    ):
        """Should accept requests from registered devices."""
        # First register the device
        reg_response = client.post(
            "/api/register-device",
            json=test_device
        )
        assert reg_response.status_code == 200
        
        # Mock Gemini response
        mock_response = json.dumps({
            "product_name": "Test Product",
            "ingredients": [
                {"name": "Flour", "quantity": 100, "unit": "g", 
                 "calories": 364, "protein": 10, "carbs": 76, "fat": 1}
            ],
            "total_calories": 364,
            "total_protein": 10,
            "total_carbs": 76,
            "total_fat": 1,
            "warnings": []
        })
        
        with patch.object(
            client.app.state.gemini_client, 
            'analyze_image',
            new_callable=AsyncMock,
            return_value=mock_response
        ):
            body = json.dumps({
                "image": sample_image_base64,
                "context": {"allergies": [], "dietary_preferences": [], "medical_conditions": []}
            })
            headers = auth_headers("/api/analyze-product", body)
            
            response = client.post(
                "/api/analyze-product",
                content=body,
                headers={**headers, "Content-Type": "application/json"}
            )
            
            assert response.status_code == 200
            data = response.json()
            assert data["product_name"] == "Test Product"
            assert len(data["ingredients"]) == 1


class TestDeviceRegistration:
    """Tests for POST /api/register-device"""
    
    def test_register_device_success(self, client: TestClient, test_device):
        """Should successfully register a new device."""
        response = client.post("/api/register-device", json=test_device)
        
        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert data["message"] == "Device registered"
    
    def test_register_device_duplicate(self, client: TestClient, test_device):
        """Should reject duplicate device registration."""
        # First registration
        client.post("/api/register-device", json=test_device)
        
        # Second registration should fail
        response = client.post("/api/register-device", json=test_device)
        
        assert response.status_code == 400
        data = response.json()
        assert data["detail"]["code"] == "DEVICE_EXISTS"
    
    def test_register_device_invalid_uuid(self, client: TestClient):
        """Should reject invalid device UUID format."""
        response = client.post(
            "/api/register-device",
            json={"device_id": "not-a-uuid", "device_secret": "a" * 32}
        )
        
        assert response.status_code == 422
    
    def test_register_device_short_secret(self, client: TestClient):
        """Should reject device secret that's too short."""
        response = client.post(
            "/api/register-device",
            json={
                "device_id": "12345678-1234-4123-8123-123456789abc",
                "device_secret": "short"
            }
        )
        
        assert response.status_code == 422
