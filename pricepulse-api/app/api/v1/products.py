"""
Định nghĩa REST endpoints phiên bản v1 cho quản lý danh sách sản phẩm theo dõi.
Bao gồm CRUD sản phẩm (URL nguồn, tên, giá mục tiêu) và gắn với ProductService.

"""
from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.dependencies import get_db
from app.schemas.product import ProductCreate, ProductResponse, ProductUpdate
from app.services.product_service import ProductService

router = APIRouter(prefix="/products", tags=["Products"])


@router.post("/", response_model=ProductResponse, status_code=status.HTTP_201_CREATED)
async def create_product(
    product_in: ProductCreate,
    db: AsyncSession = Depends(get_db),
):
    service = ProductService(db)
    return await service.create_product(product_in)


@router.get("/", response_model=list[ProductResponse])
async def list_products(
    active_only: bool = False,
    skip: int = 0,
    limit: int = 100,
    db: AsyncSession = Depends(get_db),
):
    service = ProductService(db)
    return await service.get_products(active_only=active_only, skip=skip, limit=limit)


@router.get("/{product_id}", response_model=ProductResponse)
async def get_product(
    product_id: int,
    db: AsyncSession = Depends(get_db),
):
    service = ProductService(db)
    return await service.get_product_by_id(product_id)


@router.patch("/{product_id}", response_model=ProductResponse)
async def update_product(
    product_id: int,
    product_in: ProductUpdate,
    db: AsyncSession = Depends(get_db),
):
    service = ProductService(db)
    return await service.update_product(product_id, product_in)


@router.post("/{product_id}/scrape", response_model=ProductResponse)
async def trigger_manual_scrape(
    product_id: int,
    db: AsyncSession = Depends(get_db),
):
    """Kích hoạt cào giá thủ công ngay lập tức cho một sản phẩm."""
    service = ProductService(db)
    await service.scrape_and_update_product(product_id)
    return await service.get_product_by_id(product_id)


@router.delete("/{product_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_product(
    product_id: int,
    db: AsyncSession = Depends(get_db),
):
    service = ProductService(db)
    await service.delete_product(product_id)