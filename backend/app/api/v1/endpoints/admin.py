from typing import List, Optional
from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.ext.asyncio import AsyncSession
from app.api.deps import get_date_filter_params, get_pagination_params
from app.core.database import get_db
from app.schemas.admin import (
    AdminOverviewStats,
    AdminUserCreate,
    AdminUserListItem,
    AdminUserUpdateStatus,
    UserReadingsResponse
)
from app.schemas.location import OperadorLiveLocation, MuestraGeoreferenciada
from app.schemas.reading import LecturaSensorResponse
from app.services.admin_service import AdminService
from app.services.location_service import LocationService

router = APIRouter()

@router.get(
    "/stats",
    response_model=AdminOverviewStats,
    summary="Resumen general de administración",
    description="Retorna métricas globales sobre usuarios registrados, sesiones conectadas y mediciones en campo."
)
async def get_overview_stats(db: AsyncSession = Depends(get_db)):
    service = AdminService(db)
    return await service.get_overview_stats()

@router.get(
    "/users",
    response_model=List[AdminUserListItem],
    summary="Listar todos los usuarios y su actividad",
    description="Retorna el listado de todos los operadores creados, si tienen sesión abierta y cuántas lecturas han tomado."
)
async def list_users(db: AsyncSession = Depends(get_db)):
    service = AdminService(db)
    return await service.list_users_with_stats()

@router.post(
    "/users",
    status_code=status.HTTP_201_CREATED,
    summary="Crear nuevo usuario desde el panel",
    description="Permite al administrador crear una nueva cuenta de operador."
)
async def create_user(user_in: AdminUserCreate, db: AsyncSession = Depends(get_db)):
    service = AdminService(db)
    user = await service.create_user_admin(user_in)
    return {
        "message": "Usuario creado correctamente.",
        "id_usuario": user.id_usuario,
        "username": user.username
    }

@router.get(
    "/users/{id_usuario}/lecturas",
    response_model=UserReadingsResponse,
    summary="Consultar datos y lecturas tomadas por un usuario",
    description="Retorna la lista de todas las mediciones de campo registradas por el operador seleccionado y sus promedios."
)
async def get_user_readings(
    id_usuario: int,
    pagination: dict = Depends(get_pagination_params),
    date_filters: dict = Depends(get_date_filter_params),
    db: AsyncSession = Depends(get_db)
):
    service = AdminService(db)
    user, readings, total, promedios = await service.get_user_readings(
        id_usuario=id_usuario,
        limit=pagination["limit"],
        offset=pagination["offset"],
        fecha_desde=date_filters["fecha_desde"],
        fecha_hasta=date_filters["fecha_hasta"]
    )
    return UserReadingsResponse(
        id_usuario=user.id_usuario if user else 0,
        username=user.username if user else "todos",
        nombre_completo=user.nombre_completo if user else "Todos los Operadores",
        total_lecturas=total,
        promedios=promedios,
        lecturas=[LecturaSensorResponse.model_validate(r) for r in readings]
    )

@router.post(
    "/users/{id_usuario}/toggle-status",
    summary="Activar o desactivar cuenta de usuario",
    description="Cambia el estado de la cuenta. Si se desactiva, su sesión abierta se cierra de inmediato."
)
async def toggle_status(
    id_usuario: int,
    status_in: AdminUserUpdateStatus,
    db: AsyncSession = Depends(get_db)
):
    service = AdminService(db)
    user = await service.toggle_user_status(id_usuario, status_in.activo)
    return {
        "message": f"Usuario {'activado' if user.activo else 'desactivado'} correctamente.",
        "activo": user.activo
    }

@router.post(
    "/users/{id_usuario}/revoke-session",
    summary="Cerrar forzadamente la sesión activa de un usuario",
    description="Invalida el session_id del usuario para desconectarlo del móvil de inmediato."
)
async def revoke_session(
    id_usuario: int,
    db: AsyncSession = Depends(get_db)
):
    service = AdminService(db)
    await service.revoke_user_session(id_usuario)
    return {"message": "Sesión del usuario cerrada exitosamente."}

# --- ENDPOINTS PARA MAPA DE ADMINISTRACIÓN ---

@router.get(
    "/map/live",
    response_model=List[OperadorLiveLocation],
    summary="Última localización en vivo de los operadores",
    description="Retorna la posición GPS más reciente reportada por cada técnico en campo."
)
async def get_map_live_operators(db: AsyncSession = Depends(get_db)):
    service = LocationService(db)
    return await service.get_live_operators()

@router.get(
    "/map/muestras",
    response_model=List[MuestraGeoreferenciada],
    summary="Muestras agronómicas georreferenciadas",
    description="Retorna todas las lecturas registradas con coordenadas GPS para pintar marcadores en el mapa."
)
async def get_map_muestras(
    id_usuario: Optional[int] = Query(None, description="Filtrar por ID de operador"),
    limit: int = Query(300, ge=1, le=1000),
    db: AsyncSession = Depends(get_db)
):
    service = LocationService(db)
    return await service.get_georeferenced_samples(id_usuario=id_usuario, limit=limit)

@router.get(
    "/map/users/{id_usuario}/ruta",
    summary="Ruta y recorrido histórico del operador",
    description="Retorna la secuencia de coordenadas GPS registradas por el usuario para trazar su recorrido."
)
async def get_user_route(
    id_usuario: int,
    limit: int = Query(200, ge=1, le=1000),
    db: AsyncSession = Depends(get_db)
):
    service = LocationService(db)
    route = await service.get_user_route(id_usuario=id_usuario, limit=limit)
    return {"id_usuario": id_usuario, "total_puntos": len(route), "ruta": route}
