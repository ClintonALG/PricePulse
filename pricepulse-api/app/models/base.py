"""
Khai báo Base model SQLAlchemy 2.0 (DeclarativeBase) dùng chung cho mọi bảng.
Chứa convention metadata/timestamp nếu dự án thống nhất sau này.

"""
from app.core.database import Base

__all__ = ["Base"]
