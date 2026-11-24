from datetime import datetime, timedelta, timezone
from typing import Any, Dict, List, Optional, Tuple
from sqlalchemy import select, func, and_
from sqlalchemy.ext.asyncio import AsyncSession
from app.models.reading import LecturaSensor

class ReadingRepository:
    def __init__(self, session: AsyncSession):
        self.session = session

    async def is_duplicate(
        self,
        id_nodo: int,
        f_cnt: Optional[int],
        medido_en: datetime
    ) -> bool:
        """
        Determina si una lectura es un duplicado por retransmisión RF o reintento de webhook.
        1. Si f_cnt está presente: busca si ya existe ese f_cnt para el mismo nodo.
        2. Si no hay f_cnt: busca si existe una lectura con la misma fecha medido_en (+/- 2 segundos).
        """
        if f_cnt is not None:
            stmt = select(func.count(LecturaSensor.id_lectura)).where(
                and_(
                    LecturaSensor.id_nodo == id_nodo,
                    LecturaSensor.f_cnt == f_cnt
                )
            )
            res = await self.session.execute(stmt)
            return res.scalar_one() > 0

        # Comprobación de ventana temporal estrecha solo si no hay f_cnt
        delta = timedelta(seconds=2)
        stmt_time = select(func.count(LecturaSensor.id_lectura)).where(
            and_(
                LecturaSensor.id_nodo == id_nodo,
                LecturaSensor.medido_en >= (medido_en - delta),
                LecturaSensor.medido_en <= (medido_en + delta)
            )
        )
        res_time = await self.session.execute(stmt_time)
        return res_time.scalar_one() > 0

    async def create(self, reading: LecturaSensor) -> LecturaSensor:
        self.session.add(reading)
        await self.session.flush()
        await self.session.refresh(reading)
        return reading

    async def get_latest(self, id_nodo: int) -> Optional[LecturaSensor]:
        stmt = (
            select(LecturaSensor)
            .where(LecturaSensor.id_nodo == id_nodo)
            .order_by(LecturaSensor.registrado_en.desc())
            .limit(1)
        )
        result = await self.session.execute(stmt)
        return result.scalar_one_or_none()

    async def list_by_node(
        self,
        id_nodo: int,
        limit: int = 50,
        offset: int = 0,
        fecha_desde: Optional[datetime] = None,
        fecha_hasta: Optional[datetime] = None
    ) -> Tuple[List[LecturaSensor], int]:
        filters = [LecturaSensor.id_nodo == id_nodo]

        if fecha_desde:
            filters.append(LecturaSensor.registrado_en >= fecha_desde)
        if fecha_hasta:
            filters.append(LecturaSensor.registrado_en <= fecha_hasta)

        # Total
        count_stmt = select(func.count(LecturaSensor.id_lectura)).where(and_(*filters))
        total_res = await self.session.execute(count_stmt)
        total = total_res.scalar_one()

        # Datos
        stmt = (
            select(LecturaSensor)
            .where(and_(*filters))
            .order_by(LecturaSensor.registrado_en.desc())
            .offset(offset)
            .limit(limit)
        )
        result = await self.session.execute(stmt)
        readings = list(result.scalars().all())

        return readings, total

    async def get_statistics(
        self,
        id_nodo: int,
        fecha_desde: Optional[datetime] = None,
        fecha_hasta: Optional[datetime] = None
    ) -> Dict[str, Any]:
        filters = [LecturaSensor.id_nodo == id_nodo]
        if fecha_desde:
            filters.append(LecturaSensor.registrado_en >= fecha_desde)
        if fecha_hasta:
            filters.append(LecturaSensor.registrado_en <= fecha_hasta)

        # Consulta agregada eficiente
        stmt = select(
            func.count(LecturaSensor.id_lectura).label("total"),
            # temp_ambiente
            func.min(LecturaSensor.temp_ambiente).label("min_temp_amb"),
            func.max(LecturaSensor.temp_ambiente).label("max_temp_amb"),
            func.avg(LecturaSensor.temp_ambiente).label("avg_temp_amb"),
            func.count(LecturaSensor.temp_ambiente).label("cnt_temp_amb"),
            # humedad_ambiente
            func.min(LecturaSensor.humedad_ambiente).label("min_hum_amb"),
            func.max(LecturaSensor.humedad_ambiente).label("max_hum_amb"),
            func.avg(LecturaSensor.humedad_ambiente).label("avg_hum_amb"),
            func.count(LecturaSensor.humedad_ambiente).label("cnt_hum_amb"),
            # temp_termopar
            func.min(LecturaSensor.temp_termopar).label("min_temp_ter"),
            func.max(LecturaSensor.temp_termopar).label("max_temp_ter"),
            func.avg(LecturaSensor.temp_termopar).label("avg_temp_ter"),
            func.count(LecturaSensor.temp_termopar).label("cnt_temp_ter"),
            # humedad_suelo
            func.min(LecturaSensor.humedad_suelo).label("min_hum_sue"),
            func.max(LecturaSensor.humedad_suelo).label("max_hum_sue"),
            func.avg(LecturaSensor.humedad_suelo).label("avg_hum_sue"),
            func.count(LecturaSensor.humedad_suelo).label("cnt_hum_sue"),
            # ph_agua
            func.min(LecturaSensor.ph_agua).label("min_ph"),
            func.max(LecturaSensor.ph_agua).label("max_ph"),
            func.avg(LecturaSensor.ph_agua).label("avg_ph"),
            func.count(LecturaSensor.ph_agua).label("cnt_ph"),
            # rssi
            func.min(LecturaSensor.rssi).label("min_rssi"),
            func.max(LecturaSensor.rssi).label("max_rssi"),
            func.avg(LecturaSensor.rssi).label("avg_rssi"),
            func.count(LecturaSensor.rssi).label("cnt_rssi"),
            # snr
            func.min(LecturaSensor.snr).label("min_snr"),
            func.max(LecturaSensor.snr).label("max_snr"),
            func.avg(LecturaSensor.snr).label("avg_snr"),
            func.count(LecturaSensor.snr).label("cnt_snr")
        ).where(and_(*filters))

        result = await self.session.execute(stmt)
        row = result.fetchone()

        if not row or row.total == 0:
            return {"total": 0, "metrics": {}}

        def _fmt(val):
            return round(float(val), 2) if val is not None else None

        metrics = {
            "temp_ambiente": {
                "min": _fmt(row.min_temp_amb), "max": _fmt(row.max_temp_amb),
                "avg": _fmt(row.avg_temp_amb), "conteo": row.cnt_temp_amb
            },
            "humedad_ambiente": {
                "min": _fmt(row.min_hum_amb), "max": _fmt(row.max_hum_amb),
                "avg": _fmt(row.avg_hum_amb), "conteo": row.cnt_hum_amb
            },
            "temp_termopar": {
                "min": _fmt(row.min_temp_ter), "max": _fmt(row.max_temp_ter),
                "avg": _fmt(row.avg_temp_ter), "conteo": row.cnt_temp_ter
            },
            "humedad_suelo": {
                "min": _fmt(row.min_hum_sue), "max": _fmt(row.max_hum_sue),
                "avg": _fmt(row.avg_hum_sue), "conteo": row.cnt_hum_sue
            },
            "ph_agua": {
                "min": _fmt(row.min_ph), "max": _fmt(row.max_ph),
                "avg": _fmt(row.avg_ph), "conteo": row.cnt_ph
            },
            "rssi": {
                "min": _fmt(row.min_rssi), "max": _fmt(row.max_rssi),
                "avg": _fmt(row.avg_rssi), "conteo": row.cnt_rssi
            },
            "snr": {
                "min": _fmt(row.min_snr), "max": _fmt(row.max_snr),
                "avg": _fmt(row.avg_snr), "conteo": row.cnt_snr
            }
        }

        return {"total": row.total, "metrics": metrics}
