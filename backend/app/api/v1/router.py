from fastapi import APIRouter
from app.api.v1.endpoints import ingest, nodes, readings, stats, auth, admin, location

api_router = APIRouter()

api_router.include_router(auth.router, prefix="/auth", tags=["Autenticación de Usuarios"])
api_router.include_router(admin.router, prefix="/admin", tags=["Gestión de Administrador"])
api_router.include_router(location.router, prefix="/ubicaciones", tags=["Localización y GPS"])
api_router.include_router(ingest.router, tags=["Ingesta Gateway LoRaWAN"])
api_router.include_router(nodes.router, prefix="/nodos", tags=["Nodos Sensores"])
api_router.include_router(readings.router, prefix="/lecturas", tags=["Lecturas de Sensores"])
api_router.include_router(stats.router, prefix="/estadisticas", tags=["Estadísticas Agroambientales"])
