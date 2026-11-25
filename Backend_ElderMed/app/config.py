from pathlib import Path

from pydantic import AnyHttpUrl, Field, SecretStr, field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_prefix="ELDERMED_",
        env_file=".env",
        env_file_encoding="utf-8",
        hide_input_in_errors=True,
    )

    cors_origins: tuple[AnyHttpUrl, ...] = ()
    supabase_url: AnyHttpUrl | None = None
    supabase_publishable_key: SecretStr | None = None
    supabase_admin_key: SecretStr | None = None
    database_url: SecretStr | None = None
    dose_worker_database_url: SecretStr | None = None
    link_token_key: SecretStr | None = Field(default=None, min_length=32)
    ocr_model_dir: Path = Path(__file__).resolve().parents[1] / ".ocr-models"

    @field_validator("supabase_url")
    @classmethod
    def validate_auth_origin(cls, url: AnyHttpUrl | None) -> AnyHttpUrl | None:
        if url is None:
            return None
        cls.validate_origins((url,))
        if url.scheme != "https" and url.host not in {
            "127.0.0.1",
            "localhost",
            "[::1]",
        }:
            raise ValueError("Supabase requires HTTPS outside loopback")
        return url

    @field_validator("cors_origins")
    @classmethod
    def validate_origins(
        cls, origins: tuple[AnyHttpUrl, ...]
    ) -> tuple[AnyHttpUrl, ...]:
        for origin in origins:
            if (
                origin.username is not None
                or origin.password is not None
                or origin.path not in (None, "/")
                or origin.query is not None
                or origin.fragment is not None
                or "*" in (origin.host or "")
            ):
                raise ValueError("CORS requires an explicit HTTP(S) origin")
        return origins
