from datetime import datetime
from typing import List, Optional
from pydantic import BaseModel, ConfigDict, Field

class LecturaSensorBase(BaseModel):
    id_usuario: Optional[int] = Field(None, description="ID del usuario u operador que registró la lectura", examples=[1])
    latitud: Optional[float] = Field(None, ge=-90.0, le=90.0, description="Latitud GPS WGS84", examples=[4.7110])
    longitud: Optional[float] = Field(None, ge=-180.0, le=180.0, description="Longitud GPS WGS84", examples=[-74.0721])
    temp_ambiente: Optional[float] = Field(None, ge=-40.0, le=85.0, description="Temperatura del aire en °C", examples=[24.5])
    humedad_ambiente: Optional[float] = Field(None, ge=0.0, le=100.0, description="Humedad relativa del aire en %", examples=[65.2])
    temp_termopar: Optional[float] = Field(None, ge=-50.0, le=150.0, description="Temperatura de sonda/suelo en °C", examples=[21.8])
    humedad_suelo: Optional[float] = Field(None, ge=0.0, le=100.0, description="Humedad del suelo en %", examples=[34.0])
    ph_agua: Optional[float] = Field(None, ge=0.0, le=14.0, description="Nivel de pH (0 a 14)", examples=[6.8])
    rssi: Optional[float] = Field(None, le=0.0, ge=-150.0, description="Indicador RSSI en dBm", examples=[-85.0])
    snr: Optional[float] = Field(None, ge=-30.0, le=30.0, description="Relación Señal/Ruido en dB", examples=[8.5])
    f_cnt: Optional[int] = Field(None, ge=0, description="Contador de trama LoRaWAN", examples=[125])
    bateria_voltaje: Optional[float] = Field(None, ge=0.0, le=15.0, description="Voltaje de la batería en V", examples=[3.72])
    medido_en: Optional[datetime] = Field(None, description="Fecha de muestreo real en el campo")

class LecturaManualCreate(BaseModel):
    id_nodo: int = Field(..., description="ID del nodo o parcela donde se tomó la muestra", examples=[1])
    latitud: Optional[float] = Field(None, ge=-90.0, le=90.0, description="Latitud GPS de la muestra", examples=[4.7110])
    longitud: Optional[float] = Field(None, ge=-180.0, le=180.0, description="Longitud GPS de la muestra", examples=[-74.0721])
    precision_m: Optional[float] = Field(None, description="Precisión en metros de la lectura GPS")
    temp_ambiente: Optional[float] = Field(None, ge=-40.0, le=85.0, description="Temperatura del aire en °C", examples=[24.5])
    humedad_ambiente: Optional[float] = Field(None, ge=0.0, le=100.0, description="Humedad relativa del aire en %", examples=[65.2])
    temp_termopar: Optional[float] = Field(None, ge=-50.0, le=150.0, description="Temperatura de suelo en °C", examples=[21.8])
    humedad_suelo: Optional[float] = Field(None, ge=0.0, le=100.0, description="Humedad del suelo en %", examples=[34.0])
    ph_agua: Optional[float] = Field(None, ge=0.0, le=14.0, description="Nivel de pH (0 a 14)", examples=[6.8])
    bateria_voltaje: Optional[float] = Field(None, ge=0.0, le=15.0, description="Voltaje del equipo en V", examples=[3.7])
    medido_en: Optional[datetime] = Field(None, description="Fecha y hora de muestreo")

class LecturaSensorResponse(LecturaSensorBase):
    model_config = ConfigDict(from_attributes=True)

    id_lectura: int = Field(..., description="Identificador único de la lectura")
    id_nodo: int = Field(..., description="ID del nodo asociado")
    registrado_en: datetime = Field(..., description="Fecha de recepción y registro en el servidor (UTC)")
    medido_en: datetime = Field(..., description="Fecha real de medición")

class LecturaSensorListResponse(BaseModel):
    total: int = Field(..., description="Total de registros encontrados con los filtros dados")
    id_nodo: Optional[int] = Field(None, description="ID del nodo consultado")
    limit: int = Field(..., description="Límite por página")
    offset: int = Field(..., description="Desplazamiento")
    lecturas: List[LecturaSensorResponse] = Field(..., description="Lista de mediciones ordenadas cronológicamente")
