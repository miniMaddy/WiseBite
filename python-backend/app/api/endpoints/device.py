# POST /api/register-device
from fastapi import APIRouter, HTTPException, Request
from app.models.requests import DeviceRegistrationRequest
from app.models.responses import DeviceRegistrationResponse

router = APIRouter()


@router.post("/register-device", response_model=DeviceRegistrationResponse)
async def register_device(
    request: Request,
    body: DeviceRegistrationRequest
) -> DeviceRegistrationResponse:
    """
    Register a new anonymous device.
    
    Called once on first app launch. Stores device_id → device_secret
    mapping for HMAC validation.
    
    Security:
        - No rate limiting on this endpoint (one-time call)
        - Device secret is stored for HMAC verification
    """
    registry = request.app.state.device_registry
    
    # Check if device already exists
    if await registry.exists(body.device_id):
        raise HTTPException(
            status_code=400,
            detail={"code": "DEVICE_EXISTS", "message": "Device already registered"}
        )
    
    # Store device
    await registry.register(body.device_id, body.device_secret)
    
    return DeviceRegistrationResponse(success=True, message="Device registered")
