# pricepulse-api

Hệ thống theo dõi và phân tích biến động giá tự động. Backend FastAPI theo kiến trúc Layered Architecture (Controller → Service → Repository).

## Yêu cầu

- Python 3.11+
- PostgreSQL (Supabase) — điền `DATABASE_URL` trong `.env`

## Tạo môi trường ảo và cài thư viện

```powershell
cd pricepulse-api
python -m venv venv
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt
playwright install
```

Linux/macOS:

```bash
cd pricepulse-api
python -m venv venv
source venv/bin/activate
pip install -r requirements.txt
playwright install
```

## Cấu hình môi trường

```powershell
copy .env.example .env
```

Chỉnh `DATABASE_URL` trong `.env` theo chuỗi kết nối Supabase (driver `postgresql+asyncpg`).

## Chạy API

```powershell
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Tài liệu OpenAPI khi đã triển khai router: `http://127.0.0.1:8000/docs`.

## Cấu trúc tầng

| Tầng | Thư mục | Vai trò |
|------|---------|---------|
| Controller | `app/api` | Endpoint HTTP, dependency injection |
| Schema | `app/schemas` | Pydantic DTO validate request/response |
| Service | `app/services` | Nghiệp vụ (giá mục tiêu, % biến động) |
| Repository | `app/repositories` | Truy vấn SQLAlchemy |
| Model | `app/models` | ORM SQLAlchemy 2.0 |
| Scraper / Worker | `app/scrapers`, `app/workers` | Cào giá và lịch chạy nền |
