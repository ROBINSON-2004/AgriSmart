from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession
from app.api.deps import get_current_user, get_date_filter_params, get_pagination_params
from app.core.database import get_db
from app.models.user import Usuario
from app.schemas.reading import LecturaManualCreate, LecturaSensorListResponse, LecturaSensorResponse
from app.services.reading_service import ReadingService

router = APIRouter()

@router.post(
    "",
    response_model=LecturaSensorResponse,
    status_code=status.HTTP_201_CREATED,
    summary="Registrar medición de campo por operador",
    description="Permite a un operador autenticado ingresar una lectura de muestreo manual o sensor en campo, vinculada a su cuenta de usuario."
)
async def registrar_lectura_manual(
    lectura_in: LecturaManualCreate,
    current_user: Usuario = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    service = ReadingService(db)
    reading = await service.create_manual_reading(lectura_in, current_user.id_usuario)
    return LecturaSensorResponse.model_validate(reading)

@router.get(
    "/{id_nodo}",
    response_model=LecturaSensorListResponse,
    summary="Consultar mediciones históricas",
    description="""
    Retorna la serie cronológica de mediciones captadas por un nodo específico.
    Soporta paginación (`limit`, `offset`) y filtros por rango de fechas (`fecha_desde`, `fecha_hasta`).
    """
)
async def consultar_mediciones_historicas(
    id_nodo: int,
    pagination: dict = Depends(get_pagination_params),
    date_filters: dict = Depends(get_date_filter_params),
    db: AsyncSession = Depends(get_db)
):
    service = ReadingService(db)
    readings, total = await service.get_historical_readings(
        id_nodo=id_nodo,
        limit=pagination["limit"],
        offset=pagination["offset"],
        fecha_desde=date_filters["fecha_desde"],
        fecha_hasta=date_filters["fecha_hasta"]
    )

    return LecturaSensorListResponse(
        total=total,
        id_nodo=id_nodo,
        limit=pagination["limit"],
        offset=pagination["offset"],
        lecturas=[LecturaSensorResponse.model_validate(r) for r in readings]
    )

@router.get(
    "/{id_nodo}/ultima",
    response_model=LecturaSensorResponse,
    summary="Consultar la última medición",
    description="Obtiene en tiempo real el registro más reciente transmitido por el nodo sensor especificado."
)
async def consultar_ultima_medicion(
    id_nodo: int,
    db: AsyncSession = Depends(get_db)
):
    service = ReadingService(db)
    latest = await service.get_latest_reading(id_nodo)
    return LecturaSensorResponse.model_validate(latest)
