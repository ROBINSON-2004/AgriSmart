import re
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional, Union
from pydantic import BaseModel, Field, field_validator, model_validator
from app.schemas.reading import LecturaSensorBase

class DirectIngestPayload(LecturaSensorBase):
    dev_eui: str = Field(
        ...,
        description="DevEUI del nodo LoRaWAN (16 caracteres hex)",
        examples=["A84041000181A001"]
    )

    @field_validator("dev_eui")
    @classmethod
    def clean_dev_eui(cls, v: str) -> str:
        cleaned = v.strip().upper().replace(":", "").replace("-", "")
        if not re.match(r"^[0-9A-F]{16}$", cleaned):
            raise ValueError("dev_eui debe contener 16 caracteres hexadecimales válidos.")
        return cleaned

class GatewayWebhookPayload(BaseModel):
    """
    Carga útil genérica y adaptable para gateways RAK7240CV2 (WisGateOS 2 y ChirpStack v4).
    Acepta tanto formatos aplanados directos como payloads anidados con 'object', 'rxInfo' y 'data'.
    """
    # Identificación del nodo (puede venir como dev_eui, deveui, devEUI, devEui)
    dev_eui: Optional[str] = None
    deveui: Optional[str] = None
    devEUI: Optional[str] = None

    # Contador de trama
    f_cnt: Optional[int] = None
    fCnt: Optional[int] = None

    # Parámetros de calidad RF
    rssi: Optional[float] = None
    snr: Optional[float] = None
    rxInfo: Optional[List[Dict[str, Any]]] = None

    # Metadatos temporales
    time: Optional[Union[str, datetime]] = None
    timestamp: Optional[Union[int, float]] = None
    medido_en: Optional[datetime] = None

    # Mediciones directas en raíz
    temp_ambiente: Optional[float] = None
    humedad_ambiente: Optional[float] = None
    temp_termopar: Optional[float] = None
    humedad_suelo: Optional[float] = None
    ph_agua: Optional[float] = None
    bateria_voltaje: Optional[float] = None

    # Mediciones decodificadas dentro del objeto 'object' de WisGateOS / ChirpStack
    object: Optional[Dict[str, Any]] = None

    # Datos adicionales
    extra: Optional[Dict[str, Any]] = None

    @model_validator(mode="before")
    @classmethod
    def normalize_gateway_payload(cls, data: Any) -> Any:
        if not isinstance(data, dict):
            return data

        # Extraer dev_eui de cualquier variante
        raw_eui = data.get("dev_eui") or data.get("deveui") or data.get("devEUI") or data.get("devEui")
        if not raw_eui and isinstance(data.get("deviceInfo"), dict):
            raw_eui = data["deviceInfo"].get("devEui") or data["deviceInfo"].get("devEUI")

        if raw_eui:
            cleaned = str(raw_eui).strip().upper().replace(":", "").replace("-", "")
            data["dev_eui"] = cleaned

        # Extraer f_cnt
        if data.get("f_cnt") is None and data.get("fCnt") is not None:
            data["f_cnt"] = data.get("fCnt")

        # Extraer RSSI y SNR si vienen anidados en rxInfo (estándar LoRaWAN Gateway)
        rx_info = data.get("rxInfo")
        if isinstance(rx_info, list) and len(rx_info) > 0:
            first_rx = rx_info[0]
            if isinstance(first_rx, dict):
                if data.get("rssi") is None and "rssi" in first_rx:
                    data["rssi"] = float(first_rx["rssi"])
                if data.get("snr") is None and "snr" in first_rx:
                    data["snr"] = float(first_rx["snr"])

        # Si las mediciones vienen en 'object', extraerlas si no están en raíz
        obj = data.get("object")
        if isinstance(obj, dict):
            mapping = {
                "temp_ambiente": ["temp_ambiente", "temperature", "temp", "temperatura_aire"],
                "humedad_ambiente": ["humedad_ambiente", "humidity", "hum", "humedad_aire"],
                "temp_termopar": ["temp_termopar", "soil_temperature", "soil_temp", "termopar"],
                "humedad_suelo": ["humedad_suelo", "soil_moisture", "hum_suelo"],
                "ph_agua": ["ph_agua", "ph", "water_ph"],
                "bateria_voltaje": ["bateria_voltaje", "battery", "vbat", "voltaje"]
            }
            for field, aliases in mapping.items():
                if data.get(field) is None:
                    for alias in aliases:
                        if alias in obj and obj[alias] is not None:
                            try:
                                data[field] = float(obj[alias])
                                break
                            except (ValueError, TypeError):
                                pass

        # Procesar fecha de medición si viene en 'time' o 'timestamp'
        if data.get("medido_en") is None:
            if data.get("time"):
                try:
                    if isinstance(data["time"], str):
                        data["medido_en"] = datetime.fromisoformat(data["time"].replace("Z", "+00:00"))
                except Exception:
                    pass
            elif data.get("timestamp"):
                try:
                    ts = float(data["timestamp"])
                    if ts > 1e11:  # Epoch en milisegundos
                        ts = ts / 1000.0
                    data["medido_en"] = datetime.fromtimestamp(ts, tz=timezone.utc)
                except Exception:
                    pass

        return data

class IngestResponse(BaseModel):
    status: str = Field("success", description="Resultado de la ingesta (success, duplicate_ignored)")
    message: str = Field(..., description="Mensaje explicativo del procesamiento")
    id_lectura: Optional[int] = Field(None, description="ID de la lectura almacenada (None si fue duplicada o rechazada)")
    dev_eui: str = Field(..., description="DevEUI del nodo")
    id_nodo: int = Field(..., description="ID del nodo registrado")
    duplicado: bool = Field(False, description="Indica si la trama fue omitida por duplicidad")
    registrado_en: datetime = Field(..., description="Timestamp de recepción en servidor")
    medido_en: datetime = Field(..., description="Timestamp de medición real")
