import os
from typing import List, Optional
from pydantic_settings import BaseSettings, SettingsConfigDict

class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore"
    )

    # General
    PROJECT_NAME: str = "AgriSmart IoT Platform"
    VERSION: str = "1.0.0"
    API_V1_STR: str = "/api/v1"
    ENVIRONMENT: str = "production"
    DEBUG: bool = False

    # Base de Datos PostgreSQL 16
    POSTGRES_DB: str = "campamento_agro_db"
    POSTGRES_USER: str = "agrismart_admin"
    POSTGRES_PASSWORD: str = "AgriSmart_SecurePass_2026!"
    POSTGRES_HOST: str = "postgres_db"
    POSTGRES_PORT: int = 5432

    # Cadenas de conexión (calculadas o tomadas de .env)
    DATABASE_URL: str = os.getenv(
        "DATABASE_URL",
        "postgresql+asyncpg://agrismart_admin:AgriSmart_SecurePass_2026!@postgres_db:5432/campamento_agro_db"
    )
    DATABASE_SYNC_URL: str = os.getenv(
        "DATABASE_SYNC_URL",
        "postgresql://agrismart_admin:AgriSmart_SecurePass_2026!@postgres_db:5432/campamento_agro_db"
    )

    # Autenticación de Gateway LoRaWAN y Webhooks
    GATEWAY_WEBHOOK_TOKEN: str = os.getenv("GATEWAY_WEBHOOK_TOKEN", "AgriSmart_Gateway_Secret_2026")
    REQUIRE_WEBHOOK_AUTH: bool = True

    # JWT y Sesiones de Usuario
    SECRET_KEY: str = os.getenv("SECRET_KEY", "AgriSmart_SuperSecret_JwtKey_2026_RobustSalt!")
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60 * 24 * 7  # 7 días de validez máxima del token

    # Comportamiento de Nodos
    AUTO_PROVISION_NODES: bool = True  # Registra automáticamente nodos válidos nuevos que transmitan

    # Paginación
    DEFAULT_PAGE_LIMIT: int = 50
    MAX_PAGE_LIMIT: int = 1000

    # CORS para aplicaciones Flutter en red LAN
    CORS_ORIGINS: List[str] = ["*"]

settings = Settings()
