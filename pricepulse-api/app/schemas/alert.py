"""
Pydantic DTOs cho cấu hình và trạng thái cảnh báo giảm giá.
Validate ngưỡng, kênh thông báo và payload phản hồi lịch sử kích hoạt.

"""
from datetime import datetime
from decimal import Decimal

from pydantic import BaseModel, ConfigDict


class AlertResponse(BaseModel):
    id: int
    product_id: int
    old_price: Decimal
    new_price: Decimal
    target_price: Decimal
    message: str
    is_read: bool
    triggered_at: datetime

    model_config = ConfigDict(from_attributes=True)