import re
from datetime import datetime, timezone
from sqlalchemy.ext.asyncio import AsyncSession
from app.core.config import settings
from app.core.exceptions import (
    InvalidGatewayPayloadException,
    NodeInactiveException,
    NodeNotFoundException
)
from app.core.logging import logger
from app.models.reading import LecturaSensor
from app.repositories.node_repository import NodeRepository
from app.repositories.reading_repository import ReadingRepository
from app.schemas.ingest import GatewayWebhookPayload, IngestResponse
from app.schemas.node import NodoCreate

class IngestService:
    def __init__(self, session: AsyncSession):
        self.session = session
        self.node_repo = NodeRepository(session)
        self.reading_repo = ReadingRepository(session)

    async def process_gateway_payload(self, payload: GatewayWebhookPayload) -> IngestResponse:
        dev_eui = payload.dev_eui
        if not dev_eui:
            logger.error("Rechazado paquete de gateway: Ausencia de DevEUI en el payload.")
            raise InvalidGatewayPayloadException("El payload no contiene un identificador 'dev_eui' válido.")

        # Validar que cumpla con el estándar LoRaWAN (16 caracteres hexadecimales)
        dev_eui_clean = dev_eui.strip().upper().replace(":", "").replace("-", "")
        if not re.match(r"^[0-9A-F]{16}$", dev_eui_clean):
            logger.warning("Rechazado paquete de gateway: DevEUI '%s' no cumple formato de 16 hex.", dev_eui)
            raise InvalidGatewayPayloadException(
                f"El identificador DevEUI '{dev_eui}' no es válido. Debe contener exactamente 16 caracteres hexadecimales."
            )

        dev_eui = dev_eui_clean

        # 1. Buscar o aprovisionar nodo con protección ante condiciones de carrera en alta concurrencia
        node = await self.node_repo.get_by_dev_eui(dev_eui)
        if not node:
            if settings.AUTO_PROVISION_NODES:
                logger.info("Auto-aprovisionando nuevo nodo LoRaWAN con DevEUI: %s", dev_eui)
                node_in = NodoCreate(
                    dev_eui=dev_eui,
                    nombre=f"Nodo Auto-{dev_eui[-4:]}",
                    parcela="Sector General",
                    activo=True
                )
                try:
                    node = await self.node_repo.create(node_in)
                except Exception as exc:
                    # En concurrencia de ráfaga, otro hilo pudo crear el nodo en la misma ventana temporal
                    await self.session.rollback()
                    node = await self.node_repo.get_by_dev_eui(dev_eui)
                    if not node:
                        logger.error("Error al auto-aprovisionar nodo %s: %s", dev_eui, str(exc))
                        raise
            else:
                logger.warning("Nodo no reconocido y auto-aprovisionamiento deshabilitado: %s", dev_eui)
                raise NodeNotFoundException(f"DevEUI {dev_eui} no registrado en el sistema.")

        # 2. Verificar estado operativo
        if not node.activo:
            logger.warning("Paquete ignorado: Nodo %s (ID %d) está marcado como inactivo.", dev_eui, node.id_nodo)
            raise NodeInactiveException(dev_eui)

        # 3. Separación estricta de tiempos: Medición real vs Recepción de servidor
        registrado_en = datetime.now(timezone.utc)
        medido_en = payload.medido_en if payload.medido_en is not None else registrado_en

        # 4. Control de deduplicación
        is_dup = await self.reading_repo.is_duplicate(
            id_nodo=node.id_nodo,
            f_cnt=payload.f_cnt,
            medido_en=medido_en
        )

        if is_dup:
            logger.info("Trama duplicada descartada para nodo %s (FCnt: %s, MedidoEn: %s)", dev_eui, payload.f_cnt, medido_en)
            return IngestResponse(
                status="duplicate_ignored",
                message="Trama LoRaWAN ya registrada previamente (descartada por deduplicación).",
                id_lectura=None,
                dev_eui=dev_eui,
                id_nodo=node.id_nodo,
                duplicado=True,
                registrado_en=registrado_en,
                medido_en=medido_en
            )

        # 5. Persistir medición en PostgreSQL
        reading = LecturaSensor(
            id_nodo=node.id_nodo,
            temp_ambiente=payload.temp_ambiente,
            humedad_ambiente=payload.humedad_ambiente,
            temp_termopar=payload.temp_termopar,
            humedad_suelo=payload.humedad_suelo,
            ph_agua=payload.ph_agua,
            rssi=payload.rssi,
            snr=payload.snr,
            f_cnt=payload.f_cnt,
            bateria_voltaje=payload.bateria_voltaje,
            registrado_en=registrado_en,
            medido_en=medido_en
        )

        created_reading = await self.reading_repo.create(reading)
        logger.info(
            "Telemetría registrada exitosamente: ID=%d, Nodo=%s, T=%.1f°C, H=%.1f%%, Suelo=%.1f%%",
            created_reading.id_lectura,
            dev_eui,
            payload.temp_ambiente or 0.0,
            payload.humedad_ambiente or 0.0,
            payload.humedad_suelo or 0.0
        )

        return IngestResponse(
            status="success",
            message="Telemetría procesada y almacenada exitosamente en PostgreSQL.",
            id_lectura=created_reading.id_lectura,
            dev_eui=dev_eui,
            id_nodo=node.id_nodo,
            duplicado=False,
            registrado_en=registrado_en,
            medido_en=medido_en
        )
