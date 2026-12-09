"""
Khởi tạo SQLAlchemy 2.0 Async Engine và session factory kết nối PostgreSQL (Supabase).
Cung cấp điểm gắn kết CSDL dùng chung cho Repository layer.
Không chứa logic triển khai; chỉ mô tả trách nhiệm của lớp kết nối CSDL.
"""
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine
from sqlalchemy.orm import DeclarativeBase

from app.core.config import settings

engine = create_async_engine(
    settings.DATABASE_URL,
    echo=True,  #In toàn bộ câu lệnh SQL ra terminal để debug
    pool_size=5,
    max_overflow=10,
    pool_pre_ping=True,
    connect_args={"statement_cache_size": 0},
)

AsyncSessionLocal = async_sessionmaker(
    bind=engine,
    class_=AsyncSession,
    expire_on_commit=False,
    autoflush=False,
)


class Base(DeclarativeBase):
    pass