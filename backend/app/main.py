import asyncio
import os
import time
from contextlib import asynccontextmanager
from datetime import datetime, timezone
from fastapi import FastAPI, Request, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.openapi.docs import get_swagger_ui_html
from fastapi.responses import JSONResponse, HTMLResponse
from fastapi.staticfiles import StaticFiles
from sqlalchemy import text

from app.api.v1.router import api_router
from app.core.config import settings
from app.core.database import engine
from app.core.exceptions import AgriSmartException
from app.core.logging import logger, setup_logging

start_time = time.time()

@asynccontextmanager
async def lifespan(app: FastAPI):
    # Inicio
    setup_logging()
    logger.info("Iniciando %s versión %s en entorno %s", settings.PROJECT_NAME, settings.VERSION, settings.ENVIRONMENT)
    
    # Verificar conexión con PostgreSQL
    try:
        async with engine.connect() as conn:
            await conn.execute(text("SELECT 1;"))
        logger.info("Conexión con PostgreSQL 16 verificada exitosamente.")
    except Exception as e:
        logger.error("Error al conectar con la base de datos PostgreSQL: %s", str(e))
    
    yield
    
    # Apagado
    logger.info("Cerrando pool de conexiones de base de datos...")
    await engine.dispose()
    logger.info("Backend AgriSmart detenido limpiamente.")

app = FastAPI(
    title=settings.PROJECT_NAME,
    description="""
    ## Plataforma Backend IoT para Monitoreo Agroambiental Offline
    
    API REST diseñada para operar completamente en redes aisladas (LAN / Wi-Fi local).
    
    ### Capacidades Principales:
    * **Ingesta LoRaWAN**: Receptor de tramas de gateways RAK7240CV2 (WisGateOS 2 / ChirpStack) con deduplicación y separación temporal.
    * **Gestión de Nodos**: Registro, parametrización y control de estado de nodos de campo ESP32 por DevEUI.
    * **Series Temporales**: Consulta eficiente de mediciones agroambientales (temperatura, humedad de suelo, pH, etc.) para la app Flutter.
    * **Motor Estadístico**: Agregaciones SQL instantáneas (mínimos, máximos, promedios) para analítica de cultivo.
    """,
    version=settings.VERSION,
    lifespan=lifespan,
    docs_url=None,       # Desactivado el default para evitar dependencias de CDN
    redoc_url=None,
    openapi_url="/openapi.json"
)

# Montar recursos estáticos para documentación Swagger 100% offline
static_dir = "/app/app/static" if os.path.exists("/app/app/static") else os.path.join(os.path.dirname(__file__), "static")
if os.path.exists(static_dir):
    app.mount("/static", StaticFiles(directory=static_dir), name="static")

@app.get("/docs", include_in_schema=False)
async def custom_swagger_ui_html():
    return get_swagger_ui_html(
        openapi_url=app.openapi_url,
        title=f"{settings.PROJECT_NAME} - API Docs (Offline)",
        oauth2_redirect_url=app.swagger_ui_oauth2_redirect_url,
        swagger_js_url="/static/docs/swagger-ui-bundle.js",
        swagger_css_url="/static/docs/swagger-ui.css",
        swagger_favicon_url="/static/docs/favicon.png"
    )

@app.get("/admin", response_class=HTMLResponse, include_in_schema=False)
async def admin_portal():
    admin_html_path = os.path.join(static_dir, "admin", "index.html")
    if os.path.exists(admin_html_path):
        with open(admin_html_path, "r", encoding="utf-8") as f:
            return HTMLResponse(content=f.read())
    return HTMLResponse("<h1>Panel administrativo no encontrado</h1>", status_code=404)

# Configuración de CORS para aplicaciones Flutter en red LAN
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Manejo de Excepciones de Dominio AgriSmart
@app.exception_handler(AgriSmartException)
async def agrismart_exception_handler(request: Request, exc: AgriSmartException):
    logger.warning("Excepción controlada [%s]: %s (Ruta: %s)", exc.error_code, exc.detail, request.url.path)
    return JSONResponse(
        status_code=exc.status_code,
        content={
            "error": True,
            "error_code": exc.error_code,
            "detail": exc.detail,
            "extra": exc.extra,
            "timestamp": datetime.now(timezone.utc).isoformat(),
            "path": request.url.path
        }
    )

# Manejo de Excepciones Inesperadas (500)
@app.exception_handler(Exception)
async def unhandled_exception_handler(request: Request, exc: Exception):
    logger.error("Excepción no controlada en %s: %s", request.url.path, str(exc), exc_info=True)
    return JSONResponse(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
        content={
            "error": True,
            "error_code": "INTERNAL_SERVER_ERROR",
            "detail": "Ha ocurrido un error interno en el servidor backend.",
            "timestamp": datetime.now(timezone.utc).isoformat(),
            "path": request.url.path
        }
    )

# Endpoints Raíz y Salud
@app.get("/", tags=["Diagnóstico y Sistema"])
async def root():
    return {
        "status": "online",
        "system": settings.PROJECT_NAME,
        "version": settings.VERSION,
        "environment": settings.ENVIRONMENT,
        "mode": "offline-lan",
        "admin_url": "/admin",
        "docs_url": "/docs",
        "timestamp_utc": datetime.now(timezone.utc).isoformat()
    }

@app.get("/health", tags=["Diagnóstico y Sistema"])
async def health_check():
    uptime_seconds = round(time.time() - start_time, 2)
    db_status = "connected"
    try:
        async def _check_db():
            async with engine.connect() as conn:
                await conn.execute(text("SELECT 1;"))
        await asyncio.wait_for(_check_db(), timeout=2.0)
    except Exception as e:
        db_status = f"unhealthy: {str(e)}"
    
    return {
        "status": "healthy" if db_status == "connected" else "degraded",
        "database": {
            "status": db_status,
            "name": settings.POSTGRES_DB
        },
        "uptime_seconds": uptime_seconds,
        "timestamp_utc": datetime.now(timezone.utc).isoformat()
    }

# Registrar Routers de la API v1
app.include_router(api_router, prefix=settings.API_V1_STR)
