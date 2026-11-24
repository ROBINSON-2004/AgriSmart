from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession
from app.api.deps import get_date_filter_params
from app.core.database import get_db
from app.schemas.stats import EstadisticasNodoResponse
from app.services.reading_service import ReadingService

router = APIRouter()

@router.get(
    "/{id_nodo}",
    response_model=EstadisticasNodoResponse,
    summary="Obtener estadísticas de mediciones",
    description="""
    Calcula de manera agregada y optimizada en PostgreSQL los valores mínimos, máximos, promedios y conteos
    para cada variable agroambiental registrada por el nodo (temperatura ambiente, humedad ambiente,
    temperatura de termopar/suelo, humedad de suelo, pH de agua, RSSI y SNR).
    """
)
async def obtener_estadisticas_nodo(
    id_nodo: int,
    date_filters: dict = Depends(get_date_filter_params),
    db: AsyncSession = Depends(get_db)
):
    service = ReadingService(db)
    stats = await service.get_node_statistics(
        id_nodo=id_nodo,
        fecha_desde=date_filters["fecha_desde"],
        fecha_hasta=date_filters["fecha_hasta"]
    )
    return stats
