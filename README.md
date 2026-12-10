# PricePulse — Hệ thống Theo dõi & Phân tích Biến động Giá E-Commerce

**PricePulse** là ứng dụng Full-Stack giúp theo dõi giá sản phẩm tự động từ các trang thương mại điện tử, lưu trữ lịch sử biến động giá theo chuỗi thời gian, trực quan hóa dữ liệu bằng biểu đồ và phát cảnh báo ngay khi giá giảm chạm ngưỡng mục tiêu.

> **Trạng thái hiện tại (v1.0 — Local MVP):** Hoàn thiện đầy đủ luồng nghiệp vụ khép kín từ Backend, Database đến Frontend Web/Mobile và kiểm thử tự động cho mô hình một người dùng cục bộ.

---

## Kiến trúc hệ thống

```text
┌───────────────────────────┐       REST API (JSON / UTF-8)       ┌───────────────────────────────────┐
│      Flutter Client       │ ◄─────────────────────────────────► │      FastAPI Backend (Python)     │
│   (Web / Android / iOS)   │                                     │                                   │
│                           │                                     │  ┌─────────────────────────────┐  │
│ - Material 3 Responsive   │                                     │  │   Routers / Pydantic v2     │  │
│ - PricePulseApi Service   │                                     │  └──────────────┬──────────────┘  │
│ - fl_chart Visualization  │                                     │                 ▼                 │
│ - Immutable Data Models   │                                     │  ┌─────────────────────────────┐  │
└───────────────────────────┘                                     │  │ ProductService & Scheduler  │  │
                                                                  │  │ (asyncio.Lock + Semaphore)  │  │
                                                                  │  └──────┬───────────────┬──────┘  │
                                                                  └─────────┼───────────────┼─────────┘
                                                                            │               │
                                                        SQLAlchemy Async    │               │ HTTP Scraping
                                                                            ▼               ▼
                                                                  ┌───────────────┐ ┌───────────────┐
                                                                  │  PostgreSQL   │ │  E-Commerce   │
                                                                  │  (Supabase)   │ │   Websites    │
                                                                  └───────────────┘ └───────────────┘
```

---

## Công nghệ sử dụng

### Backend (`pricepulse-api`)
* **Framework & Runtime:** Python 3.11+, FastAPI, Uvicorn (ASGI)
* **Cơ sở dữ liệu & ORM:** PostgreSQL (Supabase), SQLAlchemy (`AsyncSession`), `asyncpg`, sử dụng kiểu `Numeric(12, 2)` bảo toàn độ chính xác thập phân cho tiền tệ
* **Thu thập dữ liệu & Lập lịch:** `httpx`, `BeautifulSoup4`, `APScheduler` (quét giá định kỳ chạy ngầm)
* **Xử lý đồng thời (Concurrency):** Cơ chế khóa theo từng sản phẩm (`asyncio.Lock`) chống Race Condition khi ghi lịch sử giá kết hợp giới hạn luồng mạng (`asyncio.Semaphore`)

### Frontend (`pricepulse_app`)
* **Framework & UI:** Flutter (Dart), Material 3 (`ColorScheme.fromSeed`), bố cục Responsive đa thiết bị (`LayoutBuilder` + `CustomScrollView` / `Sliver`)
* **Quản lý mạng & Dữ liệu:** `http` (giải mã tường minh byte thô `utf8.decode`), `intl` (định dạng tiền tệ VND/USD/GBP và múi giờ địa phương), kiến trúc Model bất biến (`fromJson`)
* **Trực quan hóa dữ liệu:** `fl_chart` (biểu đồ đường lịch sử giá kèm đường tham chiếu ngưỡng mục tiêu)
* **Kiểm thử tự động:** `flutter_test`, `MockClient` (Dependency Injection giả lập phản hồi API)

---

## Cấu trúc thư mục

```text
PricePulse/
├── pricepulse-api/                 # Backend FastAPI
│   ├── app/
│   │   ├── core/                   # Cấu hình biến môi trường, kết nối Async DB
│   │   ├── models/                 # Định nghĩa bảng SQLAlchemy (Product, PriceHistory, Alert)
│   │   ├── schemas/                # Kiểm duyệt dữ liệu đầu vào/ra bằng Pydantic v2
│   │   ├── repositories/           # Tầng truy vấn dữ liệu tách biệt (Repository Pattern)
│   │   ├── services/               # Logic nghiệp vụ, khóa đồng thời, lập lịch quét
│   │   ├── scrapers/               # Bộ trích xuất giá sản phẩm từ HTML
│   │   ├── api/v1/                 # Định tuyến RESTful endpoints (/products, /analytics, /alerts)
│   │   └── main.py                 # Khởi tạo ứng dụng FastAPI & CORS
│   └── requirements.txt
│
└── pricepulse_app/                 # Frontend Flutter (Web & Mobile)
    ├── lib/
    │   ├── core/                   # Cấu hình Base URL và Timeout tập trung
    │   ├── models/                 # Ánh xạ JSON sang đối tượng Dart (Product, Analytics, Alert)
    │   ├── services/               # Lớp PricePulseApi đóng gói các lời gọi HTTP
    │   ├── widgets/                # Các thành phần UI tái sử dụng (ProductCard, AddProductDialog, AlertsBottomSheet)
    │   ├── screens/                # Màn hình chính (DashboardScreen) & Biểu đồ chi tiết (ProductDetailScreen)
    │   └── main.dart               # Điểm khởi chạy & cấu hình Theme Material 3
    ├── test/
    │   └── widget_test.dart        # Bộ kiểm thử Unit Test & Widget Test
    └── pubspec.yaml
```

---

## Hướng dẫn cài đặt và chạy cục bộ

### 1. Khởi chạy Backend (`pricepulse-api`)

```powershell
# Di chuyển vào thư mục Backend
cd pricepulse-api

# Tạo và kích hoạt môi trường ảo (Windows PowerShell)
python -m venv .venv
.venv\Scripts\Activate.ps1

# Cài đặt thư viện phụ thuộc
pip install -r requirements.txt

# Cấu hình chuỗi kết nối PostgreSQL trong file .env
# DATABASE_URL=postgresql+asyncpg://user:password@host:5432/dbname

# Khởi động máy chủ API tại cổng 8000
python -m uvicorn app.main:app --reload
```
* Tài liệu API tương tác (Swagger UI): `http://127.0.0.1:8000/docs`

### 2. Khởi chạy Frontend (`pricepulse_app`)

Mở một cửa sổ Terminal mới và thực hiện:

```powershell
# Di chuyển vào thư mục Frontend
cd pricepulse_app

# Tải các gói thư viện Flutter
flutter pub get

# Chạy bộ kiểm thử tự động (Unit & Widget Tests)
flutter test

# Khởi chạy ứng dụng trên trình duyệt Edge (hoặc Chrome)
flutter run -d edge
```

---

## Lộ trình phát triển (Version 2.0)

1. **Xác thực & Phân quyền người dùng (Authentication & Multi-tenancy):** Tích hợp JWT / Supabase Auth để cô lập danh sách sản phẩm và cảnh báo theo từng tài khoản trước khi triển khai công khai lên Cloud (Render / Vercel).
2. **Mở rộng bộ thu thập dữ liệu đa sàn:** Áp dụng Strategy Pattern cho tầng Scraper để hỗ trợ API công khai (Tiki) và trình duyệt ảo Headless (Playwright) cho các sàn render bằng JavaScript (Shopee, TikTok Shop).
3. **Đóng gói Mobile & Thông báo đẩy:** Xuất bản cài đặt Android (`.apk`) và kết nối Firebase Cloud Messaging (FCM) để gửi cảnh báo giảm giá trực tiếp tới điện thoại.
