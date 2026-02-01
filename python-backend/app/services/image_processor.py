# Base64 decode, validation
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


def get_image_dimensions(image_bytes: bytes) -> tuple[int, int]:
    """Get image dimensions from bytes."""
    image = Image.open(BytesIO(image_bytes))
    return image.size
