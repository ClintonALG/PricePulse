"""
Scraper cụ thể cho trang thương mại điện tử: lấy giá bất đồng bộ bằng httpx hoặc Playwright.
Kế thừa BaseScraper, trả về giá chuẩn hóa để worker ghi vào lịch sử.

"""
from decimal import Decimal
import json
import logging

from bs4 import BeautifulSoup
import httpx

from app.scrapers.base_scraper import BaseScraper

logger = logging.getLogger(__name__)


class EcommerceScraper(BaseScraper):
    HEADERS = {
        "User-Agent": (
            "Mozilla/5.0 (Windows NT 10.0; Win64; x64) "
            "AppleWebKit/537.36 (KHTML, like Gecko) "
            "Chrome/131.0.0.0 Safari/537.36"
        ),
        "Accept-Language": "vi-VN,vi;q=0.9,en-US;q=0.8,en;q=0.7",
    }

    PRICE_SELECTORS = [
        ".price_color",                       # Trang sandbox books.toscrape.com
        "[data-view-id='pdp_main_price']",    # Tiki
        ".product-price__current-price",      # Tiki fallback
        ".box-price-present",                 # Thế Giới Di Động / Điện Máy Xanh
        ".price",
        "[itemprop='price']",
    ]

    async def fetch_price(self, url: str) -> Decimal | None:
        try:
            async with httpx.AsyncClient(
                headers=self.HEADERS,
                follow_redirects=True,
                timeout=15.0,
            ) as client:
                response = await client.get(url)
                response.raise_for_status()
        except httpx.HTTPError as exc:
            logger.warning("Lỗi mạng khi cào URL %s: %s", url, exc)
            return None

        soup = BeautifulSoup(response.text, "html.parser")

        # Ưu tiên 1: Trích xuất từ dữ liệu có cấu trúc JSON-LD (chuẩn SEO thương mại điện tử)
        price = self._extract_from_json_ld(soup)
        if price is not None:
            return price

        # Ưu tiên 2: Trích xuất từ thẻ Meta OpenGraph
        price = self._extract_from_meta(soup)
        if price is not None:
            return price

        # Ưu tiên 3: Quét qua danh sách CSS Selectors phổ biến
        for selector in self.PRICE_SELECTORS:
            element = soup.select_one(selector)
            if element:
                raw_value = element.get("content") or element.get_text()
                price = self.clean_price(str(raw_value))
                if price is not None and price > 0:
                    return price

        logger.warning("Không tìm thấy thẻ giá phù hợp tại URL: %s", url)
        return None

    def _extract_from_json_ld(self, soup: BeautifulSoup) -> Decimal | None:
        for script in soup.find_all("script", type="application/ld+json"):
            try:
                data = json.loads(script.string or "")
                items = data if isinstance(data, list) else [data]
                for item in items:
                    offers = item.get("offers")
                    if isinstance(offers, dict) and "price" in offers:
                        return self.clean_price(str(offers["price"]))
                    if isinstance(offers, list) and offers and "price" in offers[0]:
                        return self.clean_price(str(offers[0]["price"]))
            except (json.JSONDecodeError, TypeError, AttributeError):
                continue
        return None

    def _extract_from_meta(self, soup: BeautifulSoup) -> Decimal | None:
        meta_tags = [
            ("property", "product:price:amount"),
            ("property", "og:price:amount"),
            ("name", "twitter:data1"),
        ]
        for attr, value in meta_tags:
            tag = soup.find("meta", attrs={attr: value})
            if tag and tag.get("content"):
                price = self.clean_price(str(tag["content"]))
                if price is not None and price > 0:
                    return price
        return None