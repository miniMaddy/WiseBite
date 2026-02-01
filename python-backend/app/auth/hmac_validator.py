# HMAC signature verification
import hmac
import hashlib
import time
from fastapi import Request, HTTPException
from app.utils.logging import get_logger

logger = get_logger(__name__)

TIMESTAMP_TOLERANCE_MS = 5 * 60 * 1000  # ±5 minutes


async def verify_hmac(request: Request) -> None:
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
        logger.warning("Missing authentication headers")
        raise HTTPException(
            status_code=401,
            detail={"code": "MISSING_AUTH", "message": "Missing authentication headers"}
        )
    
    # Validate timestamp (prevent replay attacks)
    try:
        request_time = int(timestamp)
        current_time = int(time.time() * 1000)
        tolerance = getattr(request.app.state, "hmac_timestamp_tolerance_ms", TIMESTAMP_TOLERANCE_MS)
        
        if abs(current_time - request_time) > tolerance:
            logger.warning(f"Timestamp expired for device {device_id[:8]}...")
            raise HTTPException(
                status_code=401,
                detail={"code": "TIMESTAMP_EXPIRED", "message": "Request timestamp expired"}
            )
    except ValueError:
        logger.warning(f"Invalid timestamp format from device {device_id[:8]}...")
        raise HTTPException(
            status_code=401,
            detail={"code": "INVALID_TIMESTAMP", "message": "Invalid timestamp format"}
        )
    
    # Get device secret from registry
    registry = request.app.state.device_registry
    device_secret = await registry.get_secret(device_id)
    
    if not device_secret:
        logger.warning(f"Unknown device: {device_id[:8]}...")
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
        logger.warning(f"Invalid signature from device {device_id[:8]}...")
        raise HTTPException(
            status_code=401,
            detail={"code": "INVALID_SIGNATURE", "message": "Request signature mismatch"}
        )
    
    # Store device_id in request state for rate limiting
    request.state.device_id = device_id
    logger.debug(f"HMAC verified for device {device_id[:8]}...")
