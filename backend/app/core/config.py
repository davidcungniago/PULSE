from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    database_url: str = "sqlite:///./pulse.db"
    jwt_secret: str = ""
    jwt_expiry_minutes: int = 60
    smtp_host: str = ""
    smtp_port: int = 587
    smtp_user: str = ""
    smtp_password: str = ""
    smtp_from: str = ""
    smtp_starttls: bool = True
    cors_origins: str = ""
    cors_origin_regex: str = r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$"
    demo_email: str = "demo@pulse.local"
    demo_password: str = ""
    github_raw_base_url: str = "https://raw.githubusercontent.com"
    github_api_base_url: str = "https://api.github.com"
    osv_base_url: str = "https://api.osv.dev"
    scan_http_timeout_seconds: float = 15.0
    manifest_max_bytes: int = 1024 * 1024
    it_reviewer_user_id: str = ""
    catalog_member_user_ids: str = ""

    @property
    def catalog_members(self) -> set[str]:
        return {part.strip() for part in self.catalog_member_user_ids.split(",") if part.strip()}

    @property
    def cors_origin_list(self) -> list[str]:
        return [origin.strip() for origin in self.cors_origins.split(",") if origin.strip()]


@lru_cache
def get_settings() -> Settings:
    return Settings()
