# WiseBite Backend - System Design Document

> **Version**: 1.0.0  
> **Last Updated**: January 2026  
> **Target**: Hackathon MVP with production-ready patterns

---

## Table of Contents

1. [Executive Summary](#1-executive-summary)
2. [Architecture Overview](#2-architecture-overview)
3. [Deployment Infrastructure](#3-deployment-infrastructure)
4. [Project Structure](#4-project-structure)
5. [API Specification](#5-api-specification)
6. [Authentication & Security](#6-authentication--security)
7. [LangGraph Agent Design](#7-langgraph-agent-design)
8. [Data Models](#8-data-models)
9. [External Integrations](#9-external-integrations)
10. [Observability & Evaluation](#10-observability--evaluation)
11. [Error Handling](#11-error-handling)
12. [Configuration Management](#12-configuration-management)
13. [Development Workflow](#13-development-workflow)
14. [Deployment Guide](#14-deployment-guide)

---

## 1. Executive Summary

### 1.1 Purpose

The WiseBite backend is a **stateless Python FastAPI service** that orchestrates AI agents for:
- **Product Analysis**: Extract ingredients and nutrition from food images
- **Recipe Suggestions**: Generate personalized recipes based on inventory
- **Nudge Generation**: Create motivational messages to discourage food delivery apps

### 1.2 Design Principles

| Principle | Implementation |
|-----------|----------------|
| **Privacy-First** | No PII stored on server; images are transient |
| **Stateless** | No server-side sessions; all state on client |
| **Scalable** | Containerized, auto-scaling via Azure Container Apps |
| **Observable** | Structured logging, Opik for LLM evaluation |
| **Hackathon-Ready** | Minimal DevOps overhead, fast iteration |

### 1.3 Technology Stack

| Component | Technology | Justification |
|-----------|------------|---------------|
| **Framework** | FastAPI 0.109+ | Async, OpenAPI docs, Pydantic validation |
| **Agent Orchestration** | LangGraph 0.2+ | State machines for multi-step AI flows |
| **LLM Provider** | Google Gemini 1.5 Flash | Vision + text, 1M token context, cost-effective |
| **Evaluation** | Opik | LLM-as-judge evals, tracing |
| **Deployment** | Azure Container Apps | Serverless containers, auto-scaling, zero cold start |
| **Device Registry** | Azure Table Storage | Simple key-value for device_id → secret mapping |
| **Rate Limiting** | SlowAPI + in-memory | Per-device throttling |

---

## 2. Architecture Overview

### 2.1 System Diagram

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         Azure Container Apps Environment                     │
│  ┌────────────────────────────────────────────────────────────────────────┐ │
│  │                        FastAPI Application                              │ │
│  │                                                                         │ │
│  │  ┌─────────────┐    ┌─────────────────────────────────────────────┐    │ │
│  │  │   Middleware │    │              Route Handlers                 │    │ │
│  │  │  ┌─────────┐│    │  ┌───────────┐ ┌──────────┐ ┌────────────┐ │    │ │
│  │  │  │HMAC Auth││    │  │ /analyze  │ │ /recipes │ │  /nudges   │ │    │ │
│  │  │  ├─────────┤│    │  │ -product  │ │          │ │            │ │    │ │
│  │  │  │Rate Limit│├───▶│  └─────┬─────┘ └────┬─────┘ └─────┬──────┘ │    │ │
│  │  │  ├─────────┤│    │        │            │             │        │    │ │
│  │  │  │ Logging ││    │        ▼            ▼             ▼        │    │ │
│  │  │  └─────────┘│    │  ┌─────────────────────────────────────────┐│    │ │
│  │  └─────────────┘    │  │           LangGraph Agents              ││    │ │
│  │                      │  │  ┌────────┐ ┌────────┐ ┌────────────┐  ││    │ │
│  │                      │  │  │ Vision │ │ Recipe │ │   Nudge    │  ││    │ │
│  │                      │  │  │ Agent  │ │ Agent  │ │   Agent    │  ││    │ │
│  │                      │  │  └───┬────┘ └───┬────┘ └─────┬──────┘  ││    │ │
│  │                      │  └──────┼──────────┼────────────┼─────────┘│    │ │
│  │                      └─────────┼──────────┼────────────┼──────────┘    │ │
│  └────────────────────────────────┼──────────┼────────────┼───────────────┘ │
└───────────────────────────────────┼──────────┼────────────┼─────────────────┘
                                    │          │            │
                    ┌───────────────┼──────────┼────────────┼───────────────┐
                    │               ▼          ▼            ▼               │
                    │  ┌─────────────────┐ ┌───────────┐ ┌───────────────┐  │
                    │  │  Gemini 1.5     │ │   Opik    │ │ Azure Table   │  │
                    │  │  Flash API      │ │  (Evals)  │ │ Storage       │  │
                    │  │                 │ │           │ │ (Devices)     │  │
                    │  └─────────────────┘ └───────────┘ └───────────────┘  │
                    │              External Services                         │
                    └────────────────────────────────────────────────────────┘
```

### 2.2 Request Flow

```
Android App                    Backend                         External
    │                             │                                │
    │  POST /api/analyze-product  │                                │
    │  Headers: X-Device-ID,      │                                │
    │           X-Timestamp,      │                                │
    │           X-Signature       │                                │
    │────────────────────────────▶│                                │
    │                             │                                │
    │                             │  1. Validate HMAC signature    │
    │                             │  2. Check rate limit           │
    │                             │  3. Decode base64 image        │
    │                             │                                │
    │                             │  Invoke Vision Agent           │
    │                             │─────────────────────────────────▶
    │                             │     Gemini: Analyze image      │
    │                             │◀─────────────────────────────────
    │                             │                                │
    │                             │  4. Parse structured response  │
    │                             │  5. Log to Opik (async)        │
    │                             │                                │
    │◀────────────────────────────│                                │
    │  200 OK + JSON response     │                                │
```

---

## 3. Deployment Infrastructure

### 3.1 Why Azure Container Apps (ACA)

| Requirement | ACA Solution |
|-------------|--------------|
| **Scale to zero** | Built-in, no cost when idle |
| **Auto-scale on load** | HTTP-based scaling (0→10 replicas) |
| **No Kubernetes overhead** | Fully managed, no cluster ops |
| **Built-in load balancing** | Included with ingress |
| **HTTPS by default** | Free managed certificates |
| **CI/CD integration** | GitHub Actions → ACR → ACA |

### 3.2 Resource Specifications

```yaml
# Azure Container Apps Configuration
containerApp:
  name: wisebite-api
  environment: wisebite-env
  
  configuration:
    ingress:
      external: true
      targetPort: 8000
      transport: auto  # HTTP/2 supported
    
    secrets:
      - name: gemini-api-key
        value: <from-key-vault>
      - name: opik-api-key
        value: <from-key-vault>
      - name: azure-storage-connection
        value: <from-key-vault>
  
  template:
    containers:
      - name: wisebite-api
        image: wisebiteacr.azurecr.io/wisebite-backend:latest
        resources:
          cpu: 0.5
          memory: 1Gi
        env:
          - name: GEMINI_API_KEY
            secretRef: gemini-api-key
          - name: OPIK_API_KEY
            secretRef: opik-api-key
    
    scale:
      minReplicas: 0      # Scale to zero when idle
      maxReplicas: 10     # Handle burst traffic
      rules:
        - name: http-scaling
          http:
            metadata:
              concurrentRequests: "10"  # Scale up at 10 concurrent requests
```

### 3.3 Azure Resources Required

| Resource | SKU/Tier | Purpose | Est. Cost (Hackathon) |
|----------|----------|---------|----------------------|
| **Container Apps Environment** | Consumption | Hosting | ~$0 (scale to zero) |
| **Container Registry** | Basic | Docker images | ~$5/month |
| **Table Storage** | Standard | Device registry | ~$0.01/month |
| **Key Vault** | Standard | Secrets | ~$0 (low ops) |
| **Log Analytics** | Pay-as-you-go | Logs | ~$0 (low volume) |

**Total Hackathon Cost**: < $10/month

---

## 4. Project Structure

```
python-backend/
│
├── pyproject.toml              # Project dependencies (uv/poetry)
├── Dockerfile                  # Container build
├── .env.example                # Environment template
├── .dockerignore               # Docker ignore rules
├── README.md                   # Quick start guide
│
├── app/
│   ├── __init__.py
│   ├── main.py                 # FastAPI app factory + lifespan
│   ├── config.py               # Pydantic Settings (env vars)
│   │
│   ├── api/
│   │   ├── __init__.py
│   │   ├── router.py           # Main API router
│   │   ├── endpoints/
│   │   │   ├── __init__.py
│   │   │   ├── health.py       # GET /api/health
│   │   │   ├── device.py       # POST /api/register-device
│   │   │   ├── analyze.py      # POST /api/analyze-product
│   │   │   ├── recipes.py      # POST /api/suggest-recipes
│   │   │   └── nudges.py       # POST /api/generate-nudges
│   │   └── dependencies.py     # Shared dependencies (auth, etc.)
│   │
│   ├── auth/
│   │   ├── __init__.py
│   │   ├── hmac_validator.py   # HMAC signature verification
│   │   ├── device_registry.py  # Device storage abstraction
│   │   └── rate_limiter.py     # Per-device rate limiting
│   │
│   ├── agents/
│   │   ├── __init__.py
│   │   ├── base.py             # Shared agent utilities
│   │   ├── vision_agent.py     # LangGraph: Product analysis
│   │   ├── recipe_agent.py     # LangGraph: Recipe suggestions
│   │   └── nudge_agent.py      # LangGraph: Nudge generation
│   │
│   ├── models/
│   │   ├── __init__.py
│   │   ├── requests.py         # Pydantic request schemas
│   │   ├── responses.py        # Pydantic response schemas
│   │   └── errors.py           # Error response schemas
│   │
│   ├── services/
│   │   ├── __init__.py
│   │   ├── gemini_client.py    # Gemini API wrapper
│   │   └── image_processor.py  # Base64 decode, validation
│   │
│   └── utils/
│       ├── __init__.py
│       ├── logging.py          # Structured logging setup
│       └── exceptions.py       # Custom exception classes
│
├── tests/
│   ├── __init__.py
│   ├── conftest.py             # Pytest fixtures
│   ├── test_api/
│   │   ├── test_health.py
│   │   ├── test_analyze.py
│   │   ├── test_recipes.py
│   │   └── test_nudges.py
│   └── test_agents/
│       ├── test_vision_agent.py
│       └── evals/              # Opik evaluation scripts
│           ├── eval_vision.py
│           └── eval_recipes.py
│
└── infra/
    ├── deploy.sh               # One-click deployment script
    ├── azure-container-app.yaml
    └── github-actions.yml      # CI/CD workflow
```

---

## 5. API Specification

### 5.1 Base Configuration

```python
# app/main.py
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from contextlib import asynccontextmanager

@asynccontextmanager
async def lifespan(app: FastAPI):
    # Startup: Initialize Gemini client, device registry
    app.state.gemini_client = await init_gemini_client()
    app.state.device_registry = await init_device_registry()
    yield
    # Shutdown: Cleanup resources
    await app.state.gemini_client.close()

app = FastAPI(
    title="WiseBite API",
    version="1.0.0",
    lifespan=lifespan,
    docs_url="/docs",       # Swagger UI
    redoc_url="/redoc",     # ReDoc
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],    # Restrict in production
    allow_methods=["GET", "POST"],
    allow_headers=["*"],
)
```

### 5.2 Endpoint Details

#### 5.2.1 Health Check

```python
# app/api/endpoints/health.py
from fastapi import APIRouter
from app.models.responses import HealthResponse

router = APIRouter()

@router.get("/health", response_model=HealthResponse)
async def health_check():
    """
    Health check endpoint for load balancer probes.
    
    Returns:
        status: "ok" if service is healthy
        version: Current API version
    """
    return HealthResponse(status="ok", version="1.0.0")
```

#### 5.2.2 Device Registration

```python
# app/api/endpoints/device.py
from fastapi import APIRouter, HTTPException, Request
from app.models.requests import DeviceRegistrationRequest
from app.models.responses import DeviceRegistrationResponse
from app.auth.device_registry import DeviceRegistry

router = APIRouter()

@router.post("/register-device", response_model=DeviceRegistrationResponse)
async def register_device(
    request: Request,
    body: DeviceRegistrationRequest
):
    """
    Register a new anonymous device.
    
    Called once on first app launch. Stores device_id → device_secret
    mapping for HMAC validation.
    
    Security:
        - No rate limiting on this endpoint (one-time call)
        - Device secret is hashed before storage
    """
    registry: DeviceRegistry = request.app.state.device_registry
    
    # Check if device already exists
    if await registry.exists(body.device_id):
        raise HTTPException(
            status_code=400,
            detail={"code": "DEVICE_EXISTS", "message": "Device already registered"}
        )
    
    # Store device (hash the secret)
    await registry.register(body.device_id, body.device_secret)
    
    return DeviceRegistrationResponse(success=True, message="Device registered")
```

#### 5.2.3 Analyze Product

```python
# app/api/endpoints/analyze.py
from fastapi import APIRouter, Depends, Request
from app.models.requests import AnalyzeProductRequest
from app.models.responses import AnalyzeProductResponse
from app.api.dependencies import verify_hmac, rate_limit
from app.agents.vision_agent import VisionAgent
from app.services.image_processor import decode_and_validate_image

router = APIRouter()

@router.post(
    "/analyze-product",
    response_model=AnalyzeProductResponse,
    dependencies=[Depends(verify_hmac), Depends(rate_limit)]
)
async def analyze_product(
    request: Request,
    body: AnalyzeProductRequest
):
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
        context=body.context
    )
    
    return result
```

#### 5.2.4 Suggest Recipes

```python
# app/api/endpoints/recipes.py
from fastapi import APIRouter, Depends, Request
from app.models.requests import SuggestRecipesRequest
from app.models.responses import SuggestRecipesResponse
from app.api.dependencies import verify_hmac, rate_limit
from app.agents.recipe_agent import RecipeAgent

router = APIRouter()

@router.post(
    "/suggest-recipes",
    response_model=SuggestRecipesResponse,
    dependencies=[Depends(verify_hmac), Depends(rate_limit)]
)
async def suggest_recipes(
    request: Request,
    body: SuggestRecipesRequest
):
    """
    Generate recipe suggestions based on inventory and preferences.
    
    Flow:
        1. Validate inventory items
        2. Invoke Recipe Agent (LangGraph)
        3. Filter by dietary restrictions
        4. Return top 5 recipes with YouTube queries
    
    Timeout: 10 seconds (client-side)
    """
    agent = RecipeAgent(request.app.state.gemini_client)
    result = await agent.suggest(
        inventory=body.inventory,
        meal_type=body.meal_type,
        allergies=body.allergies,
        dietary_preferences=body.dietary_preferences,
        medical_conditions=body.medical_conditions,
        max_prep_time=body.max_prep_time
    )
    
    return result
```

#### 5.2.5 Generate Nudges

```python
# app/api/endpoints/nudges.py
from fastapi import APIRouter, Depends, Request
from app.models.requests import GenerateNudgesRequest
from app.models.responses import GenerateNudgesResponse
from app.api.dependencies import verify_hmac, rate_limit
from app.agents.nudge_agent import NudgeAgent

router = APIRouter()

@router.post(
    "/generate-nudges",
    response_model=GenerateNudgesResponse,
    dependencies=[Depends(verify_hmac), Depends(rate_limit)]
)
async def generate_nudges(
    request: Request,
    body: GenerateNudgesRequest
):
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
        user_profile=body.user_profile,
        meal_history=body.meal_history,
        trigger=body.trigger
    )
    
    return result
```

---

## 6. Authentication & Security

### 6.1 HMAC Signature Verification

```python
# app/auth/hmac_validator.py
import hmac
import hashlib
import time
from fastapi import Request, HTTPException

TIMESTAMP_TOLERANCE_MS = 5 * 60 * 1000  # ±5 minutes

async def verify_hmac(request: Request):
    """
    Verify HMAC-SHA256 signature for request authentication.
    
    Headers Required:
        X-Device-ID: UUID v4 of the device
        X-Timestamp: Unix timestamp in milliseconds
        X-Signature: HMAC-SHA256 signature
    
    Signature Payload:
        timestamp + request_path + request_body
    
    Raises:
        HTTPException 401: Missing headers or invalid signature
        HTTPException 401: Timestamp outside tolerance window
    """
    # Extract headers
    device_id = request.headers.get("X-Device-ID")
    timestamp = request.headers.get("X-Timestamp")
    signature = request.headers.get("X-Signature")
    
    if not all([device_id, timestamp, signature]):
        raise HTTPException(
            status_code=401,
            detail={"code": "MISSING_AUTH", "message": "Missing authentication headers"}
        )
    
    # Validate timestamp (prevent replay attacks)
    try:
        request_time = int(timestamp)
        current_time = int(time.time() * 1000)
        if abs(current_time - request_time) > TIMESTAMP_TOLERANCE_MS:
            raise HTTPException(
                status_code=401,
                detail={"code": "TIMESTAMP_EXPIRED", "message": "Request timestamp expired"}
            )
    except ValueError:
        raise HTTPException(
            status_code=401,
            detail={"code": "INVALID_TIMESTAMP", "message": "Invalid timestamp format"}
        )
    
    # Get device secret from registry
    registry = request.app.state.device_registry
    device_secret = await registry.get_secret(device_id)
    
    if not device_secret:
        raise HTTPException(
            status_code=401,
            detail={"code": "UNKNOWN_DEVICE", "message": "Device not registered"}
        )
    
    # Reconstruct and verify signature
    body = await request.body()
    payload = f"{timestamp}{request.url.path}{body.decode()}"
    expected_signature = hmac.new(
        device_secret.encode(),
        payload.encode(),
        hashlib.sha256
    ).hexdigest()
    
    if not hmac.compare_digest(signature, expected_signature):
        raise HTTPException(
            status_code=401,
            detail={"code": "INVALID_SIGNATURE", "message": "Request signature mismatch"}
        )
    
    # Store device_id in request state for rate limiting
    request.state.device_id = device_id
```

### 6.2 Device Registry (Azure Table Storage)

```python
# app/auth/device_registry.py
from abc import ABC, abstractmethod
from azure.data.tables.aio import TableServiceClient
import hashlib

class DeviceRegistry(ABC):
    """Abstract base for device storage backends."""
    
    @abstractmethod
    async def register(self, device_id: str, device_secret: str) -> None:
        pass
    
    @abstractmethod
    async def get_secret(self, device_id: str) -> str | None:
        pass
    
    @abstractmethod
    async def exists(self, device_id: str) -> bool:
        pass


class AzureTableDeviceRegistry(DeviceRegistry):
    """
    Production device registry using Azure Table Storage.
    
    Table Schema:
        PartitionKey: "devices" (single partition for simplicity)
        RowKey: device_id (UUID)
        secret_hash: SHA256 hash of device_secret
        created_at: ISO timestamp
    """
    
    def __init__(self, connection_string: str, table_name: str = "devices"):
        self.service = TableServiceClient.from_connection_string(connection_string)
        self.table_name = table_name
        self._table = None
    
    async def _get_table(self):
        if self._table is None:
            self._table = self.service.get_table_client(self.table_name)
        return self._table
    
    async def register(self, device_id: str, device_secret: str) -> None:
        table = await self._get_table()
        secret_hash = hashlib.sha256(device_secret.encode()).hexdigest()
        entity = {
            "PartitionKey": "devices",
            "RowKey": device_id,
            "secret_hash": secret_hash,
            "created_at": datetime.utcnow().isoformat()
        }
        await table.create_entity(entity)
    
    async def get_secret(self, device_id: str) -> str | None:
        """
        Note: Returns the HASH, not the original secret.
        HMAC verification must use hashed comparison.
        """
        table = await self._get_table()
        try:
            entity = await table.get_entity("devices", device_id)
            return entity["secret_hash"]
        except:
            return None
    
    async def exists(self, device_id: str) -> bool:
        return await self.get_secret(device_id) is not None


class InMemoryDeviceRegistry(DeviceRegistry):
    """
    Development/testing registry using in-memory dict.
    
    WARNING: Data lost on restart. Use only for hackathon demo.
    """
    
    def __init__(self):
        self._devices: dict[str, str] = {}
    
    async def register(self, device_id: str, device_secret: str) -> None:
        self._devices[device_id] = device_secret
    
    async def get_secret(self, device_id: str) -> str | None:
        return self._devices.get(device_id)
    
    async def exists(self, device_id: str) -> bool:
        return device_id in self._devices
```

### 6.3 Rate Limiting

```python
# app/auth/rate_limiter.py
from slowapi import Limiter
from slowapi.util import get_remote_address
from fastapi import Request

def get_device_id(request: Request) -> str:
    """Extract device_id from request state (set by HMAC validator)."""
    return getattr(request.state, "device_id", get_remote_address(request))

# Rate limiter configuration
limiter = Limiter(
    key_func=get_device_id,
    default_limits=["100/hour", "10/minute"]  # Per device
)

# Endpoint-specific limits
RATE_LIMITS = {
    "analyze_product": "30/hour",      # Image analysis is expensive
    "suggest_recipes": "60/hour",
    "generate_nudges": "120/hour",     # Nudges are cached, more calls OK
}
```

---

## 7. LangGraph Agent Design

### 7.1 Vision Agent (Product Analysis)

```python
# app/agents/vision_agent.py
from langgraph.graph import StateGraph, END
from typing import TypedDict, Annotated
from app.services.gemini_client import GeminiClient
from app.models.responses import AnalyzeProductResponse, Ingredient
import operator

class VisionState(TypedDict):
    """State passed through the vision analysis graph."""
    image_bytes: bytes
    context: dict                          # allergies, dietary_preferences, medical_conditions
    raw_analysis: str | None               # Gemini raw output
    parsed_result: AnalyzeProductResponse | None
    error: str | None
    retry_count: Annotated[int, operator.add]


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
    "warnings": ["string"]  // Optional: allergy/condition warnings
}}
"""
    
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
            response = await self.gemini.analyze_image(
                image_bytes=state["image_bytes"],
                prompt=prompt,
                response_mime_type="application/json"
            )
            return {"raw_analysis": response}
        except Exception as e:
            return {"error": str(e), "retry_count": 1}
    
    async def _parse_response(self, state: VisionState) -> dict:
        """Parse Gemini JSON response into structured output."""
        import json
        try:
            data = json.loads(state["raw_analysis"])
            result = AnalyzeProductResponse(
                product_name=data["product_name"],
                ingredients=[Ingredient(**ing) for ing in data["ingredients"]],
                total_calories=data["total_calories"],
                total_protein=data["total_protein"],
                total_carbs=data["total_carbs"],
                total_fat=data["total_fat"]
            )
            return {"parsed_result": result}
        except (json.JSONDecodeError, KeyError) as e:
            return {"error": f"Parse error: {e}", "retry_count": 1}
    
    def _should_retry(self, state: VisionState) -> str:
        """Decide whether to retry, continue, or fail."""
        if state.get("parsed_result"):
            return "continue"
        if state.get("retry_count", 0) < 2:
            return "retry"
        return "fail"
    
    async def _validate_output(self, state: VisionState) -> dict:
        """Final validation of the parsed result."""
        result = state["parsed_result"]
        # Ensure totals are reasonable
        if result.total_calories < 0 or result.total_calories > 10000:
            return {"error": "Unrealistic calorie count"}
        return {}
    
    async def _handle_error(self, state: VisionState) -> dict:
        """Convert error to structured error response."""
        # This will be caught by the endpoint and converted to HTTP error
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
```

### 7.2 Recipe Agent

```python
# app/agents/recipe_agent.py
from langgraph.graph import StateGraph, END
from typing import TypedDict
from app.services.gemini_client import GeminiClient

class RecipeState(TypedDict):
    """State for recipe suggestion graph."""
    inventory: list[dict]
    meal_type: str
    allergies: list[str]
    dietary_preferences: list[str]
    medical_conditions: list[str]
    max_prep_time: int
    recipes: list[dict] | None
    error: str | None


class RecipeAgent:
    """
    LangGraph agent for generating recipe suggestions.
    
    Graph Structure:
        [START] → generate_recipes → filter_by_restrictions → add_youtube_queries → [END]
    """
    
    SYSTEM_PROMPT = """You are a creative chef AI. Based on the available ingredients, suggest 5 recipes.

Available Ingredients:
{inventory}

Constraints:
- Meal type: {meal_type}
- Max prep time: {max_prep_time} minutes
- Allergies to avoid: {allergies}
- Dietary preferences: {dietary_preferences}
- Medical conditions to consider: {medical_conditions}

For each recipe, provide:
1. Name and description
2. Prep time and servings
3. Full nutritional breakdown
4. Step-by-step instructions
5. A YouTube search query to find video tutorials

Respond in this exact JSON format:
{{
    "recipes": [
        {{
            "id": "unique_id",
            "name": "Recipe Name",
            "prep_time": 25,
            "servings": 2,
            "total_calories": 450,
            "protein": 35,
            "carbs": 45,
            "fat": 12,
            "ingredients": [
                {{"name": "Chicken", "quantity": 200, "unit": "g"}}
            ],
            "instructions": ["Step 1...", "Step 2..."],
            "image_url": null,
            "youtube_search_query": "grilled chicken rice recipe easy"
        }}
    ]
}}
"""
    
    def __init__(self, gemini_client: GeminiClient):
        self.gemini = gemini_client
        self.graph = self._build_graph()
    
    def _build_graph(self) -> StateGraph:
        graph = StateGraph(RecipeState)
        
        graph.add_node("generate_recipes", self._generate_recipes)
        graph.add_node("validate_and_filter", self._validate_and_filter)
        
        graph.set_entry_point("generate_recipes")
        graph.add_edge("generate_recipes", "validate_and_filter")
        graph.add_edge("validate_and_filter", END)
        
        return graph.compile()
    
    async def _generate_recipes(self, state: RecipeState) -> dict:
        """Call Gemini to generate recipes."""
        inventory_str = "\n".join(
            f"- {item['name']}: {item['quantity']} {item['unit']}"
            for item in state["inventory"]
        )
        
        prompt = self.SYSTEM_PROMPT.format(
            inventory=inventory_str,
            meal_type=state["meal_type"],
            max_prep_time=state["max_prep_time"],
            allergies=state["allergies"],
            dietary_preferences=state["dietary_preferences"],
            medical_conditions=state["medical_conditions"]
        )
        
        response = await self.gemini.generate_text(
            prompt=prompt,
            response_mime_type="application/json"
        )
        
        import json
        data = json.loads(response)
        return {"recipes": data["recipes"]}
    
    async def _validate_and_filter(self, state: RecipeState) -> dict:
        """Filter out recipes that don't meet constraints."""
        valid_recipes = []
        for recipe in state["recipes"]:
            # Check prep time
            if recipe["prep_time"] > state["max_prep_time"]:
                continue
            # Check allergens in ingredients
            ingredient_names = [i["name"].lower() for i in recipe["ingredients"]]
            if any(allergen.lower() in " ".join(ingredient_names) 
                   for allergen in state["allergies"]):
                continue
            valid_recipes.append(recipe)
        
        return {"recipes": valid_recipes[:5]}  # Return top 5
    
    async def suggest(self, **kwargs) -> dict:
        """Main entry point for recipe suggestions."""
        result = await self.graph.ainvoke(kwargs)
        return {"recipes": result["recipes"]}
```

### 7.3 Nudge Agent

```python
# app/agents/nudge_agent.py
from langgraph.graph import StateGraph, END
from typing import TypedDict
from app.services.gemini_client import GeminiClient
import uuid

class NudgeState(TypedDict):
    """State for nudge generation graph."""
    user_profile: dict
    meal_history: list[dict]
    trigger: str
    nudges: list[dict] | None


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

Respond in JSON:
{{
    "nudges": [
        {{
            "id": "nudge_1",
            "text": "💰 You've saved $60 this week by cooking at home!",
            "type": "financial_motivation",
            "priority": "high|medium|low"
        }}
    ]
}}
"""
    
    def __init__(self, gemini_client: GeminiClient):
        self.gemini = gemini_client
        self.graph = self._build_graph()
    
    def _build_graph(self) -> StateGraph:
        graph = StateGraph(NudgeState)
        
        graph.add_node("generate_nudges", self._generate_nudges)
        graph.add_node("assign_ids", self._assign_ids)
        
        graph.set_entry_point("generate_nudges")
        graph.add_edge("generate_nudges", "assign_ids")
        graph.add_edge("assign_ids", END)
        
        return graph.compile()
    
    async def _generate_nudges(self, state: NudgeState) -> dict:
        """Generate nudges using Gemini."""
        meal_history_str = "\n".join(
            f"- {m['meal']} on {m['date']}: {m['calories']} cal"
            for m in state["meal_history"][-7:]  # Last 7 meals
        )
        
        prompt = self.SYSTEM_PROMPT.format(
            health_goals=state["user_profile"].get("health_goals", "general wellness"),
            allergies=state["user_profile"].get("allergies", []),
            dietary_preferences=state["user_profile"].get("dietary_preferences", []),
            medical_conditions=state["user_profile"].get("medical_conditions", []),
            meal_history=meal_history_str or "No recent meals logged",
            trigger=state["trigger"]
        )
        
        response = await self.gemini.generate_text(
            prompt=prompt,
            response_mime_type="application/json"
        )
        
        import json
        data = json.loads(response)
        return {"nudges": data["nudges"]}
    
    async def _assign_ids(self, state: NudgeState) -> dict:
        """Ensure all nudges have unique IDs."""
        for nudge in state["nudges"]:
            if not nudge.get("id"):
                nudge["id"] = f"nudge_{uuid.uuid4().hex[:8]}"
        return {"nudges": state["nudges"]}
    
    async def generate(self, **kwargs) -> dict:
        """Main entry point for nudge generation."""
        result = await self.graph.ainvoke(kwargs)
        return {"nudges": result["nudges"]}
```

---

## 8. Data Models

### 8.1 Request Models

```python
# app/models/requests.py
from pydantic import BaseModel, Field, validator
from typing import Optional
import base64

class UserContext(BaseModel):
    """User health context for personalization."""
    allergies: list[str] = Field(default_factory=list, example=["peanuts", "dairy"])
    dietary_preferences: list[str] = Field(default_factory=list, example=["vegetarian"])
    medical_conditions: list[str] = Field(default_factory=list, example=["diabetes"])


class DeviceRegistrationRequest(BaseModel):
    """Request body for device registration."""
    device_id: str = Field(..., pattern=r"^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$")
    device_secret: str = Field(..., min_length=32, max_length=64)
    
    @validator("device_secret")
    def validate_base64(cls, v):
        try:
            base64.b64decode(v)
            return v
        except:
            raise ValueError("device_secret must be valid base64")


class AnalyzeProductRequest(BaseModel):
    """Request body for product analysis."""
    image: str = Field(..., description="Base64-encoded JPEG image")
    context: UserContext = Field(default_factory=UserContext)
    
    @validator("image")
    def validate_image_size(cls, v):
        # Estimate decoded size (base64 is ~4/3 of original)
        estimated_size = len(v) * 3 / 4
        if estimated_size > 700_000:  # ~700KB limit
            raise ValueError("Image too large. Max 500KB after compression.")
        return v


class InventoryItem(BaseModel):
    """Single item in user's inventory."""
    name: str = Field(..., min_length=1, max_length=100)
    quantity: float = Field(..., gt=0)
    unit: str = Field(..., pattern=r"^(g|kg|ml|l|piece|cup|tbsp|tsp)$")


class SuggestRecipesRequest(BaseModel):
    """Request body for recipe suggestions."""
    inventory: list[InventoryItem] = Field(..., min_items=1, max_items=50)
    meal_type: str = Field(default="any", pattern=r"^(breakfast|lunch|dinner|snack|any)$")
    allergies: list[str] = Field(default_factory=list)
    dietary_preferences: list[str] = Field(default_factory=list)
    medical_conditions: list[str] = Field(default_factory=list)
    max_prep_time: int = Field(default=60, ge=5, le=180)


class UserProfile(BaseModel):
    """User profile for nudge personalization."""
    health_goals: str = Field(default="general_wellness")
    allergies: list[str] = Field(default_factory=list)
    dietary_preferences: list[str] = Field(default_factory=list)
    medical_conditions: list[str] = Field(default_factory=list)


class MealHistoryItem(BaseModel):
    """Single meal in history."""
    meal: str = Field(..., pattern=r"^(breakfast|lunch|dinner|snack)$")
    date: str = Field(..., pattern=r"^\d{4}-\d{2}-\d{2}$")
    calories: int = Field(..., ge=0)


class GenerateNudgesRequest(BaseModel):
    """Request body for nudge generation."""
    user_profile: UserProfile
    meal_history: list[MealHistoryItem] = Field(default_factory=list, max_items=100)
    trigger: str = Field(
        default="manual",
        pattern=r"^(food_app_detected|scheduled|manual|unlock)$"
    )
```

### 8.2 Response Models

```python
# app/models/responses.py
from pydantic import BaseModel, Field
from typing import Optional

class HealthResponse(BaseModel):
    """Health check response."""
    status: str = Field(..., example="ok")
    version: str = Field(..., example="1.0.0")


class DeviceRegistrationResponse(BaseModel):
    """Device registration response."""
    success: bool
    message: str


class Ingredient(BaseModel):
    """Single ingredient with nutrition info."""
    name: str
    quantity: float
    unit: str
    calories: float
    protein: float
    carbs: float
    fat: float


class AnalyzeProductResponse(BaseModel):
    """Product analysis response."""
    product_name: str
    ingredients: list[Ingredient]
    total_calories: float
    total_protein: float
    total_carbs: float
    total_fat: float
    warnings: list[str] = Field(default_factory=list)


class RecipeIngredient(BaseModel):
    """Ingredient needed for a recipe."""
    name: str
    quantity: float
    unit: str


class Recipe(BaseModel):
    """Single recipe suggestion."""
    id: str
    name: str
    prep_time: int
    servings: int
    total_calories: float
    protein: float
    carbs: float
    fat: float
    ingredients: list[RecipeIngredient]
    instructions: list[str]
    image_url: Optional[str] = None
    youtube_search_query: str


class SuggestRecipesResponse(BaseModel):
    """Recipe suggestions response."""
    recipes: list[Recipe]


class Nudge(BaseModel):
    """Single motivational nudge."""
    id: str
    text: str
    type: str = Field(..., pattern=r"^(financial_motivation|health_reminder|recipe_suggestion|witty)$")
    priority: str = Field(..., pattern=r"^(high|medium|low)$")


class GenerateNudgesResponse(BaseModel):
    """Nudge generation response."""
    nudges: list[Nudge]
```

### 8.3 Error Models

```python
# app/models/errors.py
from pydantic import BaseModel
from typing import Optional, Any
from enum import Enum

class ErrorCode(str, Enum):
    INVALID_IMAGE = "INVALID_IMAGE"
    NO_INGREDIENTS_FOUND = "NO_INGREDIENTS_FOUND"
    NO_RECIPES_FOUND = "NO_RECIPES_FOUND"
    RATE_LIMITED = "RATE_LIMITED"
    SERVER_ERROR = "SERVER_ERROR"
    MISSING_AUTH = "MISSING_AUTH"
    INVALID_SIGNATURE = "INVALID_SIGNATURE"
    UNKNOWN_DEVICE = "UNKNOWN_DEVICE"
    DEVICE_EXISTS = "DEVICE_EXISTS"


class ErrorResponse(BaseModel):
    """Standard error response format."""
    error: bool = True
    code: ErrorCode
    message: str
    details: Optional[dict[str, Any]] = None
```

---

## 9. External Integrations

### 9.1 Gemini Client

```python
# app/services/gemini_client.py
import google.generativeai as genai
from google.generativeai.types import GenerationConfig
import asyncio
from functools import partial

class GeminiClient:
    """
    Async wrapper for Google Gemini API.
    
    Uses Gemini 1.5 Flash for:
        - Vision: Product/food image analysis
        - Text: Recipe generation, nudge creation
    """
    
    MODEL_NAME = "gemini-1.5-flash"
    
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
```

### 9.2 Image Processor

```python
# app/services/image_processor.py
import base64
from io import BytesIO
from PIL import Image
from app.utils.exceptions import InvalidImageError

MAX_IMAGE_SIZE = 500_000  # 500KB
MAX_DIMENSION = 1024
ALLOWED_FORMATS = {"JPEG", "JPG"}


def decode_and_validate_image(base64_string: str) -> bytes:
    """
    Decode base64 image and validate format/size.
    
    Args:
        base64_string: Base64-encoded image (no data URI prefix)
    
    Returns:
        Raw image bytes
    
    Raises:
        InvalidImageError: If image is invalid
    """
    try:
        # Decode base64
        image_bytes = base64.b64decode(base64_string)
    except Exception:
        raise InvalidImageError("Invalid base64 encoding")
    
    # Check size
    if len(image_bytes) > MAX_IMAGE_SIZE:
        raise InvalidImageError(
            f"Image too large: {len(image_bytes)} bytes (max {MAX_IMAGE_SIZE})"
        )
    
    # Validate format using PIL
    try:
        image = Image.open(BytesIO(image_bytes))
        
        if image.format not in ALLOWED_FORMATS:
            raise InvalidImageError(
                f"Invalid format: {image.format}. Only JPEG allowed."
            )
        
        # Check dimensions
        if max(image.size) > MAX_DIMENSION:
            raise InvalidImageError(
                f"Image too large: {image.size}. Max {MAX_DIMENSION}x{MAX_DIMENSION}."
            )
        
    except InvalidImageError:
        raise
    except Exception as e:
        raise InvalidImageError(f"Cannot open image: {e}")
    
    return image_bytes
```

---

## 10. Observability & Evaluation

### 10.1 Structured Logging

```python
# app/utils/logging.py
import logging
import json
import sys
from datetime import datetime

class JSONFormatter(logging.Formatter):
    """JSON log formatter for Azure Log Analytics ingestion."""
    
    def format(self, record: logging.LogRecord) -> str:
        log_obj = {
            "timestamp": datetime.utcnow().isoformat() + "Z",
            "level": record.levelname,
            "message": record.getMessage(),
            "logger": record.name,
            "module": record.module,
            "function": record.funcName,
            "line": record.lineno,
        }
        
        # Add extra fields
        if hasattr(record, "device_id"):
            log_obj["device_id"] = record.device_id
        if hasattr(record, "request_id"):
            log_obj["request_id"] = record.request_id
        if hasattr(record, "duration_ms"):
            log_obj["duration_ms"] = record.duration_ms
        if record.exc_info:
            log_obj["exception"] = self.formatException(record.exc_info)
        
        return json.dumps(log_obj)


def setup_logging(level: str = "INFO"):
    """Configure JSON logging for the application."""
    handler = logging.StreamHandler(sys.stdout)
    handler.setFormatter(JSONFormatter())
    
    root = logging.getLogger()
    root.setLevel(getattr(logging, level))
    root.handlers = [handler]
    
    # Silence noisy libraries
    logging.getLogger("httpx").setLevel(logging.WARNING)
    logging.getLogger("httpcore").setLevel(logging.WARNING)
```

### 10.2 Opik Integration for LLM Evaluation

```python
# tests/evals/eval_vision.py
"""
Opik evaluation suite for Vision Agent.

Run with: python -m tests.evals.eval_vision
"""
import opik
from opik.evaluation import evaluate
from opik.evaluation.metrics import Hallucination, AnswerRelevance
from app.agents.vision_agent import VisionAgent
from app.services.gemini_client import GeminiClient
import base64
import asyncio

# Initialize Opik
opik.configure(api_key="YOUR_OPIK_API_KEY")

# Test cases with ground truth
TEST_CASES = [
    {
        "image_path": "tests/fixtures/whole_wheat_bread.jpg",
        "expected": {
            "product_name": "Whole Wheat Bread",
            "min_ingredients": 3,
            "calorie_range": (150, 250),
        }
    },
    {
        "image_path": "tests/fixtures/greek_yogurt.jpg",
        "expected": {
            "product_name": "Greek Yogurt",
            "min_ingredients": 1,
            "calorie_range": (80, 150),
        }
    },
]


def load_image_base64(path: str) -> bytes:
    with open(path, "rb") as f:
        return f.read()


async def run_evaluation():
    client = GeminiClient(api_key="YOUR_GEMINI_API_KEY")
    agent = VisionAgent(client)
    
    results = []
    
    for case in TEST_CASES:
        image_bytes = load_image_base64(case["image_path"])
        
        result = await agent.analyze(
            image_bytes=image_bytes,
            context={"allergies": [], "dietary_preferences": [], "medical_conditions": []}
        )
        
        # Evaluate
        score = {
            "test_case": case["image_path"],
            "product_name_match": result.product_name.lower() == case["expected"]["product_name"].lower(),
            "ingredient_count_ok": len(result.ingredients) >= case["expected"]["min_ingredients"],
            "calories_in_range": (
                case["expected"]["calorie_range"][0] 
                <= result.total_calories 
                <= case["expected"]["calorie_range"][1]
            ),
        }
        
        results.append(score)
        
        # Log to Opik
        opik.log_evaluation(
            model="gemini-1.5-flash",
            input={"image": case["image_path"], "context": {}},
            output=result.dict(),
            expected=case["expected"],
            scores=score
        )
    
    return results


if __name__ == "__main__":
    results = asyncio.run(run_evaluation())
    print("Evaluation Results:")
    for r in results:
        print(f"  {r['test_case']}: {r}")
```

---

## 11. Error Handling

### 11.1 Custom Exceptions

```python
# app/utils/exceptions.py

class WiseBiteError(Exception):
    """Base exception for WiseBite backend."""
    
    def __init__(self, code: str, message: str, details: dict = None):
        self.code = code
        self.message = message
        self.details = details or {}
        super().__init__(message)


class InvalidImageError(WiseBiteError):
    """Raised when image validation fails."""
    
    def __init__(self, message: str):
        super().__init__(
            code="INVALID_IMAGE",
            message=message
        )


class NoIngredientsFoundError(WiseBiteError):
    """Raised when no ingredients detected in image."""
    
    def __init__(self):
        super().__init__(
            code="NO_INGREDIENTS_FOUND",
            message="Could not identify any ingredients in the image."
        )


class NoRecipesFoundError(WiseBiteError):
    """Raised when no recipes match constraints."""
    
    def __init__(self, constraints: dict):
        super().__init__(
            code="NO_RECIPES_FOUND",
            message="No recipes found matching your constraints.",
            details={"constraints": constraints}
        )


class RateLimitedError(WiseBiteError):
    """Raised when device exceeds rate limit."""
    
    def __init__(self, retry_after: int):
        super().__init__(
            code="RATE_LIMITED",
            message=f"Too many requests. Retry after {retry_after} seconds.",
            details={"retry_after": retry_after}
        )
```

### 11.2 Global Exception Handler

```python
# app/api/exception_handlers.py
from fastapi import Request, HTTPException
from fastapi.responses import JSONResponse
from app.utils.exceptions import WiseBiteError
from app.models.errors import ErrorResponse
import logging

logger = logging.getLogger(__name__)


async def wisebite_exception_handler(request: Request, exc: WiseBiteError):
    """Handle custom WiseBite exceptions."""
    logger.warning(
        f"WiseBite error: {exc.code}",
        extra={"code": exc.code, "message": exc.message, "details": exc.details}
    )
    
    status_code = {
        "INVALID_IMAGE": 400,
        "NO_INGREDIENTS_FOUND": 422,
        "NO_RECIPES_FOUND": 404,
        "RATE_LIMITED": 429,
    }.get(exc.code, 500)
    
    return JSONResponse(
        status_code=status_code,
        content=ErrorResponse(
            error=True,
            code=exc.code,
            message=exc.message,
            details=exc.details
        ).dict()
    )


async def generic_exception_handler(request: Request, exc: Exception):
    """Handle unexpected exceptions."""
    logger.exception(f"Unexpected error: {exc}")
    
    return JSONResponse(
        status_code=500,
        content=ErrorResponse(
            error=True,
            code="SERVER_ERROR",
            message="An unexpected error occurred. Please try again.",
            details={}
        ).dict()
    )
```

---

## 12. Configuration Management

### 12.1 Environment Variables

```python
# app/config.py
from pydantic_settings import BaseSettings
from functools import lru_cache

class Settings(BaseSettings):
    """
    Application settings loaded from environment variables.
    
    All secrets should be provided via environment variables,
    never hardcoded or committed to version control.
    """
    
    # Application
    app_name: str = "WiseBite API"
    app_version: str = "1.0.0"
    debug: bool = False
    log_level: str = "INFO"
    
    # Server
    host: str = "0.0.0.0"
    port: int = 8000
    
    # Gemini
    gemini_api_key: str
    
    # Opik (optional for dev)
    opik_api_key: str = ""
    opik_enabled: bool = False
    
    # Azure Storage (for device registry)
    azure_storage_connection: str = ""
    use_in_memory_registry: bool = True  # Default for hackathon
    
    # Rate Limiting
    rate_limit_per_minute: int = 10
    rate_limit_per_hour: int = 100
    
    # Security
    hmac_timestamp_tolerance_seconds: int = 300  # 5 minutes
    
    class Config:
        env_file = ".env"
        case_sensitive = False


@lru_cache
def get_settings() -> Settings:
    """Cached settings instance."""
    return Settings()
```

### 12.2 Example .env File

```bash
# .env.example - Copy to .env and fill in values

# Application
DEBUG=false
LOG_LEVEL=INFO

# Gemini API
GEMINI_API_KEY=your-gemini-api-key-here

# Opik (optional)
OPIK_API_KEY=your-opik-api-key-here
OPIK_ENABLED=false

# Azure Storage (production)
AZURE_STORAGE_CONNECTION=DefaultEndpointsProtocol=https;AccountName=...
USE_IN_MEMORY_REGISTRY=true

# Rate Limiting
RATE_LIMIT_PER_MINUTE=10
RATE_LIMIT_PER_HOUR=100
```

---

## 13. Development Workflow

### 13.1 Local Development Setup

```bash
# 1. Clone and navigate
cd python-backend

# 2. Install uv (fast Python package manager)
curl -LsSf https://astral.sh/uv/install.sh | sh

# 3. Create virtual environment and install dependencies
uv venv
source .venv/bin/activate
uv pip install -e ".[dev]"

# 4. Copy environment template
cp .env.example .env
# Edit .env with your API keys

# 5. Run development server
uvicorn app.main:app --reload --port 8000

# 6. Open API docs
open http://localhost:8000/docs
```

### 13.2 Testing

```bash
# Run all tests
pytest

# Run with coverage
pytest --cov=app --cov-report=html

# Run specific test file
pytest tests/test_api/test_analyze.py -v

# Run Opik evaluations
python -m tests.evals.eval_vision
```

### 13.3 Docker Local Build

```bash
# Build image
docker build -t wisebite-backend .

# Run container
docker run -p 8000:8000 --env-file .env wisebite-backend

# Test
curl http://localhost:8000/api/health
```

---

## 14. Deployment Guide

### 14.1 Prerequisites

```bash
# Install Azure CLI
curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash

# Login
az login

# Set subscription
az account set --subscription "Your Subscription Name"
```

### 14.2 One-Time Azure Setup

```bash
#!/bin/bash
# infra/setup-azure.sh

RESOURCE_GROUP="wisebite-rg"
LOCATION="eastus"
ACR_NAME="wisebiteacr"
ENVIRONMENT_NAME="wisebite-env"

# Create resource group
az group create --name $RESOURCE_GROUP --location $LOCATION

# Create container registry
az acr create --name $ACR_NAME --resource-group $RESOURCE_GROUP --sku Basic --admin-enabled true

# Create Container Apps environment
az containerapp env create \
  --name $ENVIRONMENT_NAME \
  --resource-group $RESOURCE_GROUP \
  --location $LOCATION

# Create table storage for device registry (optional)
az storage account create \
  --name wisebitestore \
  --resource-group $RESOURCE_GROUP \
  --location $LOCATION \
  --sku Standard_LRS

az storage table create \
  --name devices \
  --account-name wisebitestore

echo "Setup complete!"
```

### 14.3 Deployment Script

```bash
#!/bin/bash
# infra/deploy.sh

set -e

RESOURCE_GROUP="wisebite-rg"
ACR_NAME="wisebiteacr"
APP_NAME="wisebite-api"
ENVIRONMENT_NAME="wisebite-env"
IMAGE_TAG=$(git rev-parse --short HEAD)

echo "Building Docker image..."
docker build -t $ACR_NAME.azurecr.io/wisebite-backend:$IMAGE_TAG .

echo "Pushing to ACR..."
az acr login --name $ACR_NAME
docker push $ACR_NAME.azurecr.io/wisebite-backend:$IMAGE_TAG

echo "Deploying to Container Apps..."
az containerapp update \
  --name $APP_NAME \
  --resource-group $RESOURCE_GROUP \
  --image $ACR_NAME.azurecr.io/wisebite-backend:$IMAGE_TAG

echo "Deployment complete!"
az containerapp show --name $APP_NAME --resource-group $RESOURCE_GROUP --query "properties.configuration.ingress.fqdn" -o tsv
```

### 14.4 GitHub Actions CI/CD

```yaml
# infra/github-actions.yml → .github/workflows/deploy.yml

name: Deploy to Azure Container Apps

on:
  push:
    branches: [main]
    paths:
      - 'python-backend/**'

env:
  AZURE_RESOURCE_GROUP: wisebite-rg
  ACR_NAME: wisebiteacr
  APP_NAME: wisebite-api

jobs:
  build-and-deploy:
    runs-on: ubuntu-latest
    
    steps:
      - uses: actions/checkout@v4
      
      - name: Login to Azure
        uses: azure/login@v1
        with:
          creds: ${{ secrets.AZURE_CREDENTIALS }}
      
      - name: Login to ACR
        run: az acr login --name ${{ env.ACR_NAME }}
      
      - name: Build and push image
        run: |
          cd python-backend
          docker build -t ${{ env.ACR_NAME }}.azurecr.io/wisebite-backend:${{ github.sha }} .
          docker push ${{ env.ACR_NAME }}.azurecr.io/wisebite-backend:${{ github.sha }}
      
      - name: Deploy to Container Apps
        run: |
          az containerapp update \
            --name ${{ env.APP_NAME }} \
            --resource-group ${{ env.AZURE_RESOURCE_GROUP }} \
            --image ${{ env.ACR_NAME }}.azurecr.io/wisebite-backend:${{ github.sha }}
```

---

## Appendix A: Dependencies

```toml
# pyproject.toml

[project]
name = "wisebite-backend"
version = "1.0.0"
requires-python = ">=3.11"
dependencies = [
    "fastapi>=0.109.0",
    "uvicorn[standard]>=0.27.0",
    "pydantic>=2.5.0",
    "pydantic-settings>=2.1.0",
    "langgraph>=0.2.0",
    "langchain-google-genai>=1.0.0",
    "google-generativeai>=0.3.0",
    "pillow>=10.0.0",
    "slowapi>=0.1.9",
    "azure-data-tables>=12.4.0",
    "httpx>=0.26.0",
]

[project.optional-dependencies]
dev = [
    "pytest>=7.4.0",
    "pytest-asyncio>=0.23.0",
    "pytest-cov>=4.1.0",
    "opik>=0.1.0",
    "ruff>=0.1.0",
]
```

---

## Appendix B: Dockerfile

```dockerfile
# Dockerfile

FROM python:3.11-slim

WORKDIR /app

# Install uv for fast installs
RUN pip install uv

# Copy dependency files
COPY pyproject.toml .

# Install dependencies
RUN uv pip install --system -e .

# Copy application code
COPY app/ app/

# Expose port
EXPOSE 8000

# Health check
HEALTHCHECK --interval=30s --timeout=3s \
  CMD curl -f http://localhost:8000/api/health || exit 1

# Run server
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
```

---

## Appendix C: Quick Reference

### API Endpoints Summary

| Method | Path | Auth | Rate Limit | Timeout |
|--------|------|------|------------|---------|
| GET | `/api/health` | No | No | 3s |
| POST | `/api/register-device` | No | No | 5s |
| POST | `/api/analyze-product` | HMAC | 30/hr | 15s |
| POST | `/api/suggest-recipes` | HMAC | 60/hr | 10s |
| POST | `/api/generate-nudges` | HMAC | 120/hr | 10s |

### Error Codes Quick Reference

| Code | HTTP Status | Meaning |
|------|-------------|---------|
| `INVALID_IMAGE` | 400 | Image corrupt/wrong format |
| `NO_INGREDIENTS_FOUND` | 422 | Vision couldn't parse |
| `NO_RECIPES_FOUND` | 404 | No matching recipes |
| `RATE_LIMITED` | 429 | Too many requests |
| `MISSING_AUTH` | 401 | Headers missing |
| `INVALID_SIGNATURE` | 401 | HMAC mismatch |
| `SERVER_ERROR` | 500 | Unexpected error |

---

**Document Version**: 1.0.0  
**Last Updated**: January 2026  
**Authors**: WiseBite Team
