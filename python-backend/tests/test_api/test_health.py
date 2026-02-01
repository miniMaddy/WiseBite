# Health endpoint tests
import pytest
from fastapi.testclient import TestClient


class TestHealthEndpoint:
    """Tests for GET /api/health"""
    
    def test_health_check_returns_ok(self, client: TestClient):
        """Health check should return status ok."""
        response = client.get("/api/health")
        
        assert response.status_code == 200
        data = response.json()
        assert data["status"] == "ok"
        assert "version" in data
    
    def test_health_check_returns_version(self, client: TestClient):
        """Health check should include version string."""
        response = client.get("/api/health")
        
        data = response.json()
        assert data["version"] == "1.0.0"
