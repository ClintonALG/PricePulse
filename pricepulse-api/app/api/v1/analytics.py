"""
Định nghĩa REST endpoints phiên bản v1 cho truy vấn lịch sử giá và dữ liệu biểu đồ biến động.
Ủy thác tính toán % tăng/giảm, min/max cho AnalyticsService.

"""
from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.dependencies import get_db
from app.schemas.price_history import PriceAnalyticsResponse
from app.services.analytics_service import AnalyticsService

router = APIRouter(prefix="/analytics", tags=["Analytics"])


@router.get("/{product_id}", response_model=PriceAnalyticsResponse)
async def get_product_price_analytics(
    product_id: int,
    limit: int = Query(default=50, ge=1, le=500),
    db: AsyncSession = Depends(get_db),
):
    service = AnalyticsService(db)
    return await service.get_product_analytics(product_id=product_id, limit=limit)