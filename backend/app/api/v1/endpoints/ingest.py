from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession
from app.core.database import get_db
from app.core.security import verify_gateway_auth
from app.schemas.ingest import GatewayWebhookPayload, IngestResponse
from app.services.ingest_service import IngestService

router = APIRouter()

@router.post(
    "/ingesta",
    response_model=IngestResponse,
    status_code=status.HTTP_201_CREATED,
    summary="Ingesta de telemetría desde Gateway LoRaWAN RAK7240CV2",
    description="""
    Recibe, autentica, valida y persiste mediciones agroambientales provenientes del Gateway RAK7240CV2.
    
    **Compatibilidad:**
    - Cargas útiles directas estructuradas (JSON plano con `dev_eui`, `temp_ambiente`, etc.).
    - Payloads nativos de **WisGateOS 2** y **ChirpStack v4** (con decodificación en objeto `object` y metadatos `rxInfo`).
    
    **Mecanismos de Protección:**
    - Autenticación por token de webhook (`X-Gateway-Token`).
    - Detección y descarte transparente de tramas duplicadas mediante contador `f_cnt` o ventana temporal.
    - Separación explícita de `medido_en` (tiempo real en sensor) y `registrado_en` (tiempo de recepción en Ubuntu).
    """
)
async def recibir_telemetria_gateway(
    payload: GatewayWebhookPayload,
    authenticated: bool = Depends(verify_gateway_auth),
    db: AsyncSession = Depends(get_db)
):
    service = IngestService(db)
    result = await service.process_gateway_payload(payload)
    return result
