"""
Tầng Repository truy vấn SQLAlchemy Async cho bảng products.
Chịu trách nhiệm CRUD và lọc sản phẩm đang theo dõi, không chứa nghiệp vụ.

"""
from decimal import Decimal

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.product import Product
from app.schemas.product import ProductCreate, ProductUpdate


class ProductRepository:
    def __init__(self, db: AsyncSession):
        self.db = db

    async def create(self, product_in: ProductCreate) -> Product:
        db_product = Product(
            name=product_in.name,
            url=str(product_in.url),
            target_price=product_in.target_price,
            currency=product_in.currency,
        )
        self.db.add(db_product)
        await self.db.commit()
        await self.db.refresh(db_product)
        return db_product

    async def get_by_id(self, product_id: int) -> Product | None:
        stmt = select(Product).where(Product.id == product_id)
        result = await self.db.execute(stmt)
        return result.scalar_one_or_none()

    async def get_by_url(self, url: str) -> Product | None:
        stmt = select(Product).where(Product.url == url)
        result = await self.db.execute(stmt)
        return result.scalar_one_or_none()

    async def get_all(
        self, active_only: bool = False, skip: int = 0, limit: int = 100
    ) -> list[Product]:
        stmt = select(Product).order_by(Product.created_at.desc()).offset(skip).limit(limit)
        if active_only:
            stmt = stmt.where(Product.is_active.is_(True))
        result = await self.db.execute(stmt)
        return list(result.scalars().all())

    async def update_price(self, product: Product, new_price: Decimal) -> Product:
        product.current_price = new_price
        await self.db.commit()
        await self.db.refresh(product)
        return product

    async def update(self, product: Product, product_in: ProductUpdate) -> Product:
        update_data = product_in.model_dump(exclude_unset=True)
        for field, value in update_data.items():
            setattr(product, field, value)
        await self.db.commit()
        await self.db.refresh(product)
        return product

    async def delete(self, product: Product) -> None:
        await self.db.delete(product)
        await self.db.commit()