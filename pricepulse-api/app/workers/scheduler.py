"""
Tác vụ nền định kỳ kích hoạt scraper để cập nhật giá cho các sản phẩm đang theo dõi.
Lịch chạy (interval/cron) gắn với vòng đời ứng dụng FastAPI.

"""
import logging

from apscheduler.schedulers.asyncio import AsyncIOScheduler

from app.services.product_service import ProductService

logger = logging.getLogger(__name__)

scheduler = AsyncIOScheduler()


def start_scheduler(interval_minutes: int = 30) -> None:
    if not scheduler.running:
        scheduler.add_job(
            ProductService.scan_all_active_products,
            trigger="interval",
            minutes=interval_minutes,
            id="price_scan_job",
            replace_existing=True,
        )
        scheduler.start()
        logger.info("Đã khởi động Worker quét giá tự động mỗi %d phút.", interval_minutes)


def shutdown_scheduler() -> None:
    if scheduler.running:
        scheduler.shutdown(wait=False)
        logger.info("Đã tắt Worker quét giá tự động.")