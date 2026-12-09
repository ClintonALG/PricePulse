"""
Quản lý dependency injection cho FastAPI: cung cấp session CSDL (get_db)
và xác thực JWT/token (verify_token) cho các router.

"""
from collections.abc import AsyncGenerator

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import AsyncSessionLocal


async def get_db() -> AsyncGenerator[AsyncSession, None]:
    async with AsyncSessionLocal() as session:
        try:
            yield session
        except Exception:
            await session.rollback()
            raise