"""
Pydantic DTOs validate request/response cho sản phẩm (tạo, cập nhật, đọc).
Tách biệt payload API khỏi ORM model, kiểm tra URL, tên và giá mục tiêu.

"""
from datetime import datetime
from decimal import Decimal

from pydantic import BaseModel, ConfigDict, Field, HttpUrl


class ProductBase(BaseModel):
    name: str = Field(..., min_length=2, max_length=255, examples=["Laptop ASUS ROG Strix G15"])
    url: HttpUrl = Field(..., examples=["https://tiki.vn/san-pham-demo.html"])
    target_price: Decimal = Field(..., gt=0, decimal_places=2, examples=[25000000.00])
    currency: str = Field(default="VND", max_length=10)


class ProductCreate(ProductBase):
    pass


class ProductUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=2, max_length=255)
    target_price: Decimal | None = Field(default=None, gt=0, decimal_places=2)
    is_active: bool | None = None


class ProductResponse(BaseModel):
    id: int
    name: str
    url: str
    target_price: Decimal
    current_price: Decimal | None
    currency: str
    is_active: bool
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)