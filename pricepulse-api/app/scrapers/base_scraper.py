"""
Abstract Base Class chuẩn hóa giao diện cào dữ liệu giá (fetch, parse, normalize).
Mọi scraper cụ thể phải tuân thủ contract bất đồng bộ này.

"""
from abc import ABC, abstractmethod
from decimal import Decimal, InvalidOperation
import re


class BaseScraper(ABC):
    @abstractmethod
    async def fetch_price(self, url: str) -> Decimal | None:
        """Lấy giá hiện tại của sản phẩm từ đường dẫn URL."""
        pass

    @staticmethod
    def clean_price(raw_text: str) -> Decimal | None:
        """Chuẩn hóa chuỗi giá tiền (VD: '25.990.000 ₫' hoặc '£51.77') sang Decimal."""
        if not raw_text:
            return None

        text = raw_text.strip()
        # Trường hợp tiền Việt Nam dùng dấu chấm phân cách hàng nghìn (VD: 1.500.000 đ)
        if "₫" in text or "đ" in text.lower() or re.search(r"\d{1,3}(\.\d{3}){2,}", text):
            digits_only = re.sub(r"[^\d]", "", text)
            if not digits_only:
                return None
            try:
                return Decimal(digits_only)
            except InvalidOperation:
                return None

        # Trường hợp tiền quốc tế dùng dấu chấm thập phân (VD: $1,299.99 hoặc £51.77)
        cleaned = re.sub(r"[^\d.]", "", text)
        if cleaned.count(".") > 1:
            cleaned = cleaned.replace(".", "")

        try:
            return Decimal(cleaned) if cleaned else None
        except InvalidOperation:
            return None