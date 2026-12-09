"""
Đọc và validate biến môi trường từ file .env thông qua pydantic-settings.
Cung cấp Settings tập trung (DATABASE_URL và các cấu hình runtime khác).

"""
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    PROJECT_NAME: str = "PricePulse API"
    API_V1_STR: str = "/api/v1"
    DATABASE_URL: str

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )


settings = Settings()