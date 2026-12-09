"""
Pydantic DTOs cho dữ liệu lịch sử giá phục vụ biểu đồ biến động theo thời gian.
Định nghĩa shape điểm dữ liệu (timestamp, giá) và bộ lọc truy vấn.

"""
from datetime import datetime
from decimal import Decimal

from pydantic import BaseModel, ConfigDict


class PriceHistoryResponse(BaseModel):
    id: int
    product_id: int
    price: Decimal
    recorded_at: datetime

    model_config = ConfigDict(from_attributes=True)


class PriceAnalyticsResponse(BaseModel):
    product_id: int
    product_name: str
    current_price: Decimal | None
    target_price: Decimal
    lowest_price: Decimal | None
    highest_price: Decimal | None
    average_price: Decimal | None
    price_change_percent: float | None
    history: list[PriceHistoryResponse]