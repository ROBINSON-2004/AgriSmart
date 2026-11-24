from datetime import datetime
from typing import Dict, Optional
from pydantic import BaseModel, Field

class MetricaStats(BaseModel):
    min: Optional[float] = Field(None, description="Valor mínimo registrado en el período")
    max: Optional[float] = Field(None, description="Valor máximo registrado en el período")
    avg: Optional[float] = Field(None, description="Promedio aritmético en el período")
    conteo: int = Field(0, description="Cantidad de muestras válidas (no nulas)")

class EstadisticasNodoResponse(BaseModel):
    id_nodo: int = Field(..., description="ID del nodo evaluado")
    dev_eui: str = Field(..., description="DevEUI del nodo")
    nombre: str = Field(..., description="Nombre del nodo")
    parcela: str = Field(..., description="Parcela del nodo")
    fecha_desde: Optional[datetime] = Field(None, description="Filtro de inicio considerado")
    fecha_hasta: Optional[datetime] = Field(None, description="Filtro de fin considerado")
    total_lecturas: int = Field(..., description="Total de registros de telemetría analizados")
    metricas: Dict[str, MetricaStats] = Field(..., description="Estadísticas desglosadas por cada magnitud agroambiental")
