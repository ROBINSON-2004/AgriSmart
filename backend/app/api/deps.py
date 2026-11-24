from datetime import datetime
from typing import Optional
from fastapi import Query, Header, HTTPException, status, Depends
from sqlalchemy.ext.asyncio import AsyncSession
from app.core.config import settings
from app.core.database import get_db
from app.core.security import decode_access_token
from app.repositories.user_repository import UserRepository
from app.models.user import Usuario

def get_pagination_params(
    limit: int = Query(settings.DEFAULT_PAGE_LIMIT, ge=1, le=settings.MAX_PAGE_LIMIT, description="Cantidad máxima de registros a retornar"),
    offset: int = Query(0, ge=0, description="Cantidad de registros a omitir (desplazamiento)")
):
    return {"limit": limit, "offset": offset}

def get_date_filter_params(
    fecha_desde: Optional[datetime] = Query(None, description="Filtro de inicio en formato ISO 8601 (ej. 2026-11-17T00:00:00Z)"),
    fecha_hasta: Optional[datetime] = Query(None, description="Filtro de fin en formato ISO 8601 (ej. 2026-11-17T23:59:59Z)")
):
    return {"fecha_desde": fecha_desde, "fecha_hasta": fecha_hasta}

async def get_current_user(
    authorization: Optional[str] = Header(None),
    db: AsyncSession = Depends(get_db)
) -> Usuario:
    """
    Dependencia de seguridad que valida el token JWT Bearer y comprueba que el usuario
    exista y se encuentre activo.
    Permite múltiples dispositivos concurrentes en red local (LAN/Wi-Fi sin internet)
    para que cualquier dispositivo de campo pueda operar simultáneamente.
    """
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Se requiere token de autenticación Bearer.",
            headers={"WWW-Authenticate": "Bearer"}
        )

    token = authorization.split(" ", 1)[1].strip()
    payload = decode_access_token(token)
    if not payload:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token de acceso inválido o expirado.",
            headers={"WWW-Authenticate": "Bearer"}
        )

    user_id = payload.get("user_id")
    if not user_id:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token de acceso no contiene información de usuario válida.",
            headers={"WWW-Authenticate": "Bearer"}
        )

    repo = UserRepository(db)
    user = await repo.get_by_id(user_id)
    if not user or not user.activo:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Usuario no encontrado o cuenta desactivada.",
            headers={"WWW-Authenticate": "Bearer"}
        )

    return user
