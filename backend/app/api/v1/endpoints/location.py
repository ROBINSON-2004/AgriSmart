from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession
from app.api.deps import get_current_user
from app.core.database import get_db
from app.models.user import Usuario
from app.schemas.location import UbicacionCreate, UbicacionResponse
from app.services.location_service import LocationService

router = APIRouter()

@router.post(
    "",
    response_model=UbicacionResponse,
    status_code=status.HTTP_201_CREATED,
    summary="Reportar ubicación GPS de operador",
    description="Permite a la aplicación móvil enviar periódicamente o por evento la coordenada GPS del operador en campo."
)
async def reportar_ubicacion(
    loc_in: UbicacionCreate,
    current_user: Usuario = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    service = LocationService(db)
    ubicacion = await service.record_location(current_user.id_usuario, loc_in)
    return UbicacionResponse.model_validate(ubicacion)
