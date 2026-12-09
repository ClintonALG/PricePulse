"""
Tầng Repository truy vấn SQLAlchemy Async cho bảng price_history.
Chèn snapshot giá mới và lấy chuỗi thời gian theo sản phẩm/khoảng ngày.

"""
from decimal import Decimal

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.price_history import PriceHistory


class PriceRepository:
    def __init__(self, db: AsyncSession):
        self.db = db

    async def create(self, product_id: int, price: Decimal) -> PriceHistory:
        record = PriceHistory(product_id=product_id, price=price)
        self.db.add(record)
        await self.db.commit()
        await self.db.refresh(record)
        return record

    async def get_by_product_id(
        self, product_id: int, limit: int = 100
    ) -> list[PriceHistory]:
        stmt = (
            select(PriceHistory)
            .where(PriceHistory.product_id == product_id)
            .order_by(PriceHistory.recorded_at.desc())
            .limit(limit)
        )
        result = await self.db.execute(stmt)
        return list(result.scalars().all())

    async def get_stats(self, product_id: int) -> dict[str, Decimal | None]:
        stmt = select(
            func.min(PriceHistory.price).label("lowest"),
            func.max(PriceHistory.price).label("highest"),
            func.avg(PriceHistory.price).label("average"),
        ).where(PriceHistory.product_id == product_id)
        result = await self.db.execute(stmt)
        row = result.one()
        return {
            "lowest": row.lowest,
            "highest": row.highest,
            "average": Decimal(str(round(row.average, 2))) if row.average is not None else None,
        }
