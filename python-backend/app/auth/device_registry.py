# Device storage abstraction
from abc import ABC, abstractmethod
from datetime import datetime, timezone
import hashlib
from typing import Optional
from app.utils.logging import get_logger

logger = get_logger(__name__)


class DeviceRegistry(ABC):
    """Abstract base for device storage backends."""
    
    @abstractmethod
    async def register(self, device_id: str, device_secret: str) -> None:
        """Register a new device."""
        pass
    
    @abstractmethod
    async def get_secret(self, device_id: str) -> Optional[str]:
        """Get device secret (or hash)."""
        pass
    
    @abstractmethod
    async def exists(self, device_id: str) -> bool:
        """Check if device exists."""
        pass


class InMemoryDeviceRegistry(DeviceRegistry):
    """
    Development/testing registry using in-memory dict.
    
    WARNING: Data lost on restart. Use only for hackathon demo.
    """
    
    def __init__(self):
        self._devices: dict[str, str] = {}
        logger.info("InMemoryDeviceRegistry initialized")
    
    async def register(self, device_id: str, device_secret: str) -> None:
        self._devices[device_id] = device_secret
        logger.info(f"Device registered: {device_id[:8]}...")
    
    async def get_secret(self, device_id: str) -> Optional[str]:
        return self._devices.get(device_id)
    
    async def exists(self, device_id: str) -> bool:
        return device_id in self._devices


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
        # Lazy import to avoid dependency when not used
        from azure.data.tables.aio import TableServiceClient
        
        self.service = TableServiceClient.from_connection_string(connection_string)
        self.table_name = table_name
        self._table = None
        logger.info(f"AzureTableDeviceRegistry initialized for table: {table_name}")
    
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
            "created_at": datetime.now(timezone.utc).isoformat()
        }
        await table.create_entity(entity)
        logger.info(f"Device registered in Azure: {device_id[:8]}...")
    
    async def get_secret(self, device_id: str) -> Optional[str]:
        """
        Note: Returns the stored secret or hash.
        For Azure, this returns the hash. For comparison, 
        the HMAC validator should hash the incoming secret too.
        """
        table = await self._get_table()
        try:
            entity = await table.get_entity("devices", device_id)
            return entity.get("secret_hash")
        except Exception:
            return None
    
    async def exists(self, device_id: str) -> bool:
        return await self.get_secret(device_id) is not None
    
    async def close(self):
        """Close the Azure client."""
        if self._table:
            await self.service.close()
