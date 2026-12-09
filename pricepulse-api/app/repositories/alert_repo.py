"""
Tầng Repository truy vấn SQLAlchemy Async cho bảng alerts.
Lưu cấu hình ngưỡng, cập nhật trạng thái và truy vấn lịch sử kích hoạt.

"""
from decimal import Decimal

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.alert import Alert


class AlertRepository:
    def __init__(self, db: AsyncSession):
        self.db = db

    async def create(
        self,
        product_id: int,
        old_price: Decimal,
        new_price: Decimal,
        target_price: Decimal,
        message: str,
    ) -> Alert:
        alert = Alert(
            product_id=product_id,
            old_price=old_price,
            new_price=new_price,
            target_price=target_price,
            message=message,
        )
        self.db.add(alert)
        await self.db.commit()
        await self.db.refresh(alert)
        return alert

    async def get_all(self, unread_only: bool = False, limit: int = 50) -> list[Alert]:
        stmt = select(Alert).order_by(Alert.triggered_at.desc()).limit(limit)
        if unread_only:
            stmt = stmt.where(Alert.is_read.is_(False))
        result = await self.db.execute(stmt)
        return list(result.scalars().all())

    async def mark_as_read(self, alert_id: int) -> Alert | None:
        stmt = select(Alert).where(Alert.id == alert_id)
        result = await self.db.execute(stmt)
        alert = result.scalar_one_or_none()
        if alert:
            alert.is_read = True
            await self.db.commit()
            await self.db.refresh(alert)
        return alert