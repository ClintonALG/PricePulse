"""
Tầng Service nghiệp vụ quản lý sản phẩm: đăng ký theo dõi và kiểm tra giá mục tiêu.
Điều phối ProductRepository, scraper và so sánh giá hiện tại với ngưỡng mong muốn.
"""
import asyncio
from collections import defaultdict
from decimal import Decimal
import logging

from fastapi import HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import AsyncSessionLocal
from app.models.product import Product
from app.repositories.alert_repo import AlertRepository
from app.repositories.price_repo import PriceRepository
from app.repositories.product_repo import ProductRepository
from app.schemas.product import ProductCreate, ProductUpdate
from app.scrapers.ecommerce_scraper import EcommerceScraper

logger = logging.getLogger(__name__)


# [VỊ TRÍ 1] Hàm helper định dạng tiền tệ chuẩn theo từng loại đơn vị
def _format_price(amount: Decimal, currency: str) -> str:
    if currency.upper() == "VND":
        return f"{amount:,.0f} {currency}"
    # Với ngoại tệ (GBP, USD...), giữ 2 số lẻ và cắt bỏ phần thập phân .00 nếu chẵn
    formatted = f"{amount:,.2f}".rstrip("0").rstrip(".")
    return f"{formatted} {currency}"


class ProductService:
    # Từ điển lưu ổ khóa riêng trên RAM cho từng product_id.
    # Các sản phẩm khác ID vẫn quét song song; cùng ID thì buộc phải xếp hàng tuần tự.
    _product_locks: dict[int, asyncio.Lock] = defaultdict(asyncio.Lock)

    def __init__(self, db: AsyncSession):
        self.db = db
        self.product_repo = ProductRepository(db)
        self.price_repo = PriceRepository(db)
        self.alert_repo = AlertRepository(db)
        self.scraper = EcommerceScraper()

    async def create_product(self, product_in: ProductCreate) -> Product:
        existing = await self.product_repo.get_by_url(str(product_in.url))
        if existing:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Đường dẫn sản phẩm này đã tồn tại trong danh sách theo dõi.",
            )

        product = await self.product_repo.create(product_in)
        # Cào giá lần đầu ngay khi thêm sản phẩm để có dữ liệu tức thì
        await self.scrape_and_update_product(product.id)
        updated = await self.product_repo.get_by_id(product.id)
        return updated or product

    async def get_products(
        self, active_only: bool = False, skip: int = 0, limit: int = 100
    ) -> list[Product]:
        return await self.product_repo.get_all(
            active_only=active_only, skip=skip, limit=limit
        )

    async def get_product_by_id(self, product_id: int) -> Product:
        product = await self.product_repo.get_by_id(product_id)
        if not product:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail=f"Không tìm thấy sản phẩm với ID {product_id}.",
            )
        return product

    async def update_product(self, product_id: int, product_in: ProductUpdate) -> Product:
        product = await self.get_product_by_id(product_id)
        return await self.product_repo.update(product, product_in)

    async def delete_product(self, product_id: int) -> None:
        product = await self.get_product_by_id(product_id)
        await self.product_repo.delete(product)

    async def scrape_and_update_product(self, product_id: int) -> Decimal | None:
        async with self._product_locks[product_id]:
            # Bắt buộc truy vấn lại dữ liệu SAU KHI đã chiếm được khóa
            # để đảm bảo luôn đọc được current_price mới nhất từ lượt chạy trước đó.
            product = await self.product_repo.get_by_id(product_id)
            if not product or not product.is_active:
                return None

            new_price = await self.scraper.fetch_price(product.url)
            if new_price is None:
                return None

            old_price = product.current_price

            # 1. Ghi nhận điểm giá mới vào bảng chuỗi thời gian price_histories
            await self.price_repo.create(product_id=product.id, price=new_price)

            # 2. Kiểm tra điều kiện kích hoạt cảnh báo giảm giá
            is_below_target = new_price <= product.target_price
            is_price_dropped = old_price is None or new_price < old_price

            if is_below_target and is_price_dropped:
                reference_old = old_price if old_price is not None else new_price
                # [VỊ TRÍ 2] Sử dụng hàm _format_price thay cho {:,.0f}
                message = (
                    f"Sản phẩm '{product.name}' đã giảm xuống "
                    f"{_format_price(new_price, product.currency)} "
                    f"(Mục tiêu: {_format_price(product.target_price, product.currency)})."
                )
                await self.alert_repo.create(
                    product_id=product.id,
                    old_price=reference_old,
                    new_price=new_price,
                    target_price=product.target_price,
                    message=message,
                )

            # 3. Cập nhật giá hiện tại trên bảng products
            await self.product_repo.update_price(product, new_price)
            return new_price

    @classmethod
    async def scan_all_active_products(cls) -> None:
        """Quét đồng thời toàn bộ sản phẩm đang kích hoạt với giới hạn 5 luồng mạng."""
        async with AsyncSessionLocal() as session:
            repo = ProductRepository(session)
            active_products = await repo.get_all(active_only=True, limit=500)
            product_ids = [p.id for p in active_products]

        if not product_ids:
            return

        # Semaphore(5): Cho phép tối đa 5 sản phẩm khác nhau chạy mạng cùng lúc
        semaphore = asyncio.Semaphore(5)

        async def _worker(pid: int) -> None:
            async with semaphore:
                async with AsyncSessionLocal() as task_session:
                    service = cls(task_session)
                    await service.scrape_and_update_product(pid)

        logger.info("Bắt đầu chu kỳ quét giá tự động cho %d sản phẩm...", len(product_ids))
        await asyncio.gather(*(_worker(pid) for pid in product_ids), return_exceptions=True)
        logger.info("Hoàn tất chu kỳ quét giá tự động.")