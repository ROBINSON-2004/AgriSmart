from datetime import datetime
from typing import List, Optional
from pydantic import BaseModel, ConfigDict, Field

class UbicacionCreate(BaseModel):
    latitud: float = Field(..., ge=-90.0, le=90.0, description="Latitud GPS WGS84", examples=[4.7110])
    longitud: float = Field(..., ge=-180.0, le=180.0, description="Longitud GPS WGS84", examples=[-74.0721])
    precision_m: Optional[float] = Field(None, ge=0.0, description="Precisión estimada en metros", examples=[5.2])
    id_lectura: Optional[int] = Field(None, description="ID de lectura asociada si aplica")

class UbicacionResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id_ubicacion: int
    id_usuario: int
    latitud: float
    longitud: float
    precision_m: Optional[float] = None
    id_lectura: Optional[int] = None
    registrado_en: datetime

class OperadorLiveLocation(BaseModel):
    id_usuario: int
    username: str
    nombre_completo: Optional[str] = None
    activo: bool
    tiene_sesion_activa: bool
    latitud: float
    longitud: float
    precision_m: Optional[float] = None
    ultima_actualizacion: datetime
    minutos_inactivo: int

class MuestraGeoreferenciada(BaseModel):
    id_lectura: int
    id_nodo: int
    id_usuario: Optional[int] = None
    operador_username: Optional[str] = None
    operador_nombre: Optional[str] = None
    latitud: float
    longitud: float
    temp_ambiente: Optional[float] = None
    humedad_ambiente: Optional[float] = None
    temp_termopar: Optional[float] = None
    humedad_suelo: Optional[float] = None
    ph_agua: Optional[float] = None
    bateria_voltaje: Optional[float] = None
    registrado_en: datetime
