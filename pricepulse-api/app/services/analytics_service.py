"""
Tầng Service tính toán phân tích giá: % tăng/giảm, giá thấp nhất và cao nhất theo kỳ.
Đọc chuỗi thời gian từ PriceRepository và chuẩn bị dữ liệu cho biểu đồ.

"""
from fastapi import HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.repositories.price_repo import PriceRepository
from app.repositories.product_repo import ProductRepository
from app.schemas.price_history import PriceAnalyticsResponse, PriceHistoryResponse


class AnalyticsService:
    def __init__(self, db: AsyncSession):
        self.product_repo = ProductRepository(db)
        self.price_repo = PriceRepository(db)

    async def get_product_analytics(
        self, product_id: int, limit: int = 50
    ) -> PriceAnalyticsResponse:
        product = await self.product_repo.get_by_id(product_id)
        if not product:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail=f"Không tìm thấy sản phẩm với ID {product_id}.",
            )

        stats = await self.price_repo.get_stats(product_id)
        histories = await self.price_repo.get_by_product_id(product_id, limit=limit)

        # Tính phần trăm biến động giữa lần ghi nhận đầu tiên và mới nhất
        price_change_percent: float | None = None
        if len(histories) >= 2:
            latest_price = histories[0].price
            oldest_price = histories[-1].price
            if oldest_price > 0:
                change = ((latest_price - oldest_price) / oldest_price) * 100
                price_change_percent = round(float(change), 2)

        return PriceAnalyticsResponse(
            product_id=product.id,
            product_name=product.name,
            current_price=product.current_price,
            target_price=product.target_price,
            lowest_price=stats["lowest"],
            highest_price=stats["highest"],
            average_price=stats["average"],
            price_change_percent=price_change_percent,
            history=[PriceHistoryResponse.model_validate(h) for h in histories],
        )