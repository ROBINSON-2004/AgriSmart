from datetime import datetime, timezone
from typing import Any, Dict, List, Optional, Tuple
from sqlalchemy.ext.asyncio import AsyncSession
from app.core.exceptions import NodeNotFoundException
from app.models.location import UbicacionUsuario
from app.models.reading import LecturaSensor
from app.repositories.node_repository import NodeRepository
from app.repositories.reading_repository import ReadingRepository
from app.schemas.reading import LecturaManualCreate
from app.schemas.stats import EstadisticasNodoResponse, MetricaStats

class ReadingService:
    def __init__(self, session: AsyncSession):
        self.node_repo = NodeRepository(session)
        self.reading_repo = ReadingRepository(session)

    async def create_manual_reading(
        self,
        lectura_in: LecturaManualCreate,
        id_usuario: int
    ) -> LecturaSensor:
        node = await self.node_repo.get_by_id(lectura_in.id_nodo)
        if not node:
            raise NodeNotFoundException(lectura_in.id_nodo)

        reading = LecturaSensor(
            id_nodo=lectura_in.id_nodo,
            id_usuario=id_usuario,
            latitud=lectura_in.latitud,
            longitud=lectura_in.longitud,
            temp_ambiente=lectura_in.temp_ambiente,
            humedad_ambiente=lectura_in.humedad_ambiente,
            temp_termopar=lectura_in.temp_termopar,
            humedad_suelo=lectura_in.humedad_suelo,
            ph_agua=lectura_in.ph_agua,
            bateria_voltaje=lectura_in.bateria_voltaje,
            medido_en=lectura_in.medido_en or datetime.now(timezone.utc)
        )
        self.reading_repo.session.add(reading)
        await self.reading_repo.session.flush()

        # Si incluye ubicación GPS, registrar también en el historial de ubicaciones del usuario
        if lectura_in.latitud is not None and lectura_in.longitud is not None:
            ubicacion = UbicacionUsuario(
                id_usuario=id_usuario,
                latitud=lectura_in.latitud,
                longitud=lectura_in.longitud,
                precision_m=lectura_in.precision_m,
                id_lectura=reading.id_lectura,
                registrado_en=reading.registrado_en
            )
            self.reading_repo.session.add(ubicacion)

        await self.reading_repo.session.commit()
        await self.reading_repo.session.refresh(reading)
        return reading

    async def get_latest_reading(self, id_nodo: int) -> LecturaSensor:
        node = await self.node_repo.get_by_id(id_nodo)
        if not node:
            raise NodeNotFoundException(id_nodo)

        latest = await self.reading_repo.get_latest(id_nodo)
        if not latest:
            raise NodeNotFoundException(f"El nodo ID {id_nodo} no registra lecturas de sensores aún.")
        return latest

    async def get_historical_readings(
        self,
        id_nodo: int,
        limit: int = 50,
        offset: int = 0,
        fecha_desde: Optional[datetime] = None,
        fecha_hasta: Optional[datetime] = None
    ) -> Tuple[List[LecturaSensor], int]:
        node = await self.node_repo.get_by_id(id_nodo)
        if not node:
            raise NodeNotFoundException(id_nodo)

        return await self.reading_repo.list_by_node(
            id_nodo=id_nodo,
            limit=limit,
            offset=offset,
            fecha_desde=fecha_desde,
            fecha_hasta=fecha_hasta
        )

    async def get_node_statistics(
        self,
        id_nodo: int,
        fecha_desde: Optional[datetime] = None,
        fecha_hasta: Optional[datetime] = None
    ) -> EstadisticasNodoResponse:
        node = await self.node_repo.get_by_id(id_nodo)
        if not node:
            raise NodeNotFoundException(id_nodo)

        stats_data = await self.reading_repo.get_statistics(
            id_nodo=id_nodo,
            fecha_desde=fecha_desde,
            fecha_hasta=fecha_hasta
        )

        metricas_dict = {}
        for key, val in stats_data.get("metrics", {}).items():
            metricas_dict[key] = MetricaStats(
                min=val.get("min"),
                max=val.get("max"),
                avg=val.get("avg"),
                conteo=val.get("conteo", 0)
            )

        return EstadisticasNodoResponse(
            id_nodo=node.id_nodo,
            dev_eui=node.dev_eui,
            nombre=node.nombre,
            parcela=node.parcela,
            fecha_desde=fecha_desde,
            fecha_hasta=fecha_hasta,
            total_lecturas=stats_data.get("total", 0),
            metricas=metricas_dict
        )
