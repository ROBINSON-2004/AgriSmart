import re
from datetime import datetime
from typing import List, Optional
from pydantic import BaseModel, ConfigDict, Field, field_validator

class NodoBase(BaseModel):
    dev_eui: str = Field(
        ...,
        description="Identificador único EUI de 16 caracteres hexadecimales",
        examples=["A84041000181A001"]
    )
    nombre: str = Field(
        ...,
        min_length=2,
        max_length=100,
        description="Nombre o etiqueta del nodo en campo",
        examples=["Nodo Parcela Norte - Aguacate"]
    )
    parcela: str = Field(
        ...,
        min_length=2,
        max_length=100,
        description="Nombre o código de la parcela agrícola",
        examples=["Parcela-Sector-A"]
    )
    activo: bool = Field(
        default=True,
        description="Indica si el nodo está habilitado para recibir telemetría"
    )

    @field_validator("dev_eui")
    @classmethod
    def validate_dev_eui(cls, v: str) -> str:
        cleaned = v.strip().upper().replace(":", "").replace("-", "")
        if not re.match(r"^[0-9A-F]{16}$", cleaned):
            raise ValueError("El DevEUI debe contener exactamente 16 caracteres hexadecimales (ej. A84041000181A001).")
        return cleaned

class NodoCreate(NodoBase):
    pass

class NodoUpdate(BaseModel):
    nombre: Optional[str] = Field(None, min_length=2, max_length=100)
    parcela: Optional[str] = Field(None, min_length=2, max_length=100)
    activo: Optional[bool] = None

class NodoResponse(NodoBase):
    model_config = ConfigDict(from_attributes=True)

    id_nodo: int = Field(..., description="ID interno autoincremental")
    creado_en: datetime = Field(..., description="Fecha de creación en UTC")

class NodoListResponse(BaseModel):
    total: int = Field(..., description="Total de nodos existentes con los filtros aplicados")
    limit: int = Field(..., description="Cantidad máxima por página")
    offset: int = Field(..., description="Desplazamiento aplicado")
    nodos: List[NodoResponse] = Field(..., description="Listado de nodos")
