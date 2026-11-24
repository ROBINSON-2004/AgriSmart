from datetime import datetime
from typing import List, Optional
from pydantic import BaseModel, Field
from app.schemas.reading import LecturaSensorResponse

class AdminUserListItem(BaseModel):
    id_usuario: int
    username: str
    nombre_completo: Optional[str] = None
    activo: bool
    tiene_sesion_activa: bool
    total_lecturas: int
    ultima_lectura: Optional[datetime] = None
    creado_en: datetime

class AdminUserCreate(BaseModel):
    username: str = Field(..., min_length=3, max_length=50)
    password: str = Field(..., min_length=6, max_length=100)
    nombre_completo: Optional[str] = None

class AdminUserUpdateStatus(BaseModel):
    activo: bool

class AdminOverviewStats(BaseModel):
    total_usuarios: int
    usuarios_activos: int
    sesiones_conectadas: int
    total_lecturas_usuarios: int
    total_muestras_georeferenciadas: int = 0
    total_nodos: int
    total_lecturas_totales: int

class UserReadingsResponse(BaseModel):
    id_usuario: int
    username: str
    nombre_completo: Optional[str] = None
    total_lecturas: int
    promedios: dict
    lecturas: List[LecturaSensorResponse]
