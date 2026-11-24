from datetime import datetime, timezone
from typing import List, Optional
from sqlalchemy import select, desc
from sqlalchemy.ext.asyncio import AsyncSession
from app.models.location import UbicacionUsuario
from app.models.reading import LecturaSensor
from app.models.user import Usuario
from app.schemas.location import (
    UbicacionCreate,
    OperadorLiveLocation,
    MuestraGeoreferenciada
)

class LocationService:
    def __init__(self, db: AsyncSession):
        self.db = db

    async def record_location(self, user_id: int, loc_in: UbicacionCreate) -> UbicacionUsuario:
        ubicacion = UbicacionUsuario(
            id_usuario=user_id,
            latitud=loc_in.latitud,
            longitud=loc_in.longitud,
            precision_m=loc_in.precision_m,
            id_lectura=loc_in.id_lectura
        )
        self.db.add(ubicacion)
        await self.db.commit()
        await self.db.refresh(ubicacion)
        return ubicacion

    async def get_live_operators(self) -> List[OperadorLiveLocation]:
        # Obtener todos los usuarios activos
        users_result = await self.db.execute(select(Usuario).where(Usuario.activo == True))
        users = users_result.scalars().all()

        live_list: List[OperadorLiveLocation] = []
        now = datetime.now(timezone.utc)

        for u in users:
            # Obtener su última ubicación reportada
            loc_result = await self.db.execute(
                select(UbicacionUsuario)
                .where(UbicacionUsuario.id_usuario == u.id_usuario)
                .order_by(desc(UbicacionUsuario.registrado_en))
                .limit(1)
            )
            last_loc = loc_result.scalar_one_or_none()

            if last_loc:
                diff_sec = (now - last_loc.registrado_en).total_seconds()
                diff_min = max(0, int(diff_sec // 60))

                live_list.append(
                    OperadorLiveLocation(
                        id_usuario=u.id_usuario,
                        username=u.username,
                        nombre_completo=u.nombre_completo,
                        activo=u.activo,
                        tiene_sesion_activa=bool(u.session_id),
                        latitud=last_loc.latitud,
                        longitud=last_loc.longitud,
                        precision_m=last_loc.precision_m,
                        ultima_actualizacion=last_loc.registrado_en,
                        minutos_inactivo=diff_min
                    )
                )

        return live_list

    async def get_georeferenced_samples(
        self,
        id_usuario: Optional[int] = None,
        limit: int = 300
    ) -> List[MuestraGeoreferenciada]:
        query = (
            select(LecturaSensor, Usuario)
            .outerjoin(Usuario, LecturaSensor.id_usuario == Usuario.id_usuario)
            .where(LecturaSensor.latitud.isnot(None), LecturaSensor.longitud.isnot(None))
        )
        if id_usuario:
            query = query.where(LecturaSensor.id_usuario == id_usuario)

        query = query.order_by(desc(LecturaSensor.registrado_en)).limit(limit)
        result = await self.db.execute(query)

        samples: List[MuestraGeoreferenciada] = []
        for r, u in result.all():
            samples.append(
                MuestraGeoreferenciada(
                    id_lectura=r.id_lectura,
                    id_nodo=r.id_nodo,
                    id_usuario=r.id_usuario,
                    operador_username=u.username if u else None,
                    operador_nombre=u.nombre_completo if u else None,
                    latitud=r.latitud,
                    longitud=r.longitud,
                    temp_ambiente=r.temp_ambiente,
                    humedad_ambiente=r.humedad_ambiente,
                    temp_termopar=r.temp_termopar,
                    humedad_suelo=r.humedad_suelo,
                    ph_agua=r.ph_agua,
                    bateria_voltaje=r.bateria_voltaje,
                    registrado_en=r.registrado_en
                )
            )
        return samples

    async def get_user_route(self, id_usuario: int, limit: int = 200) -> List[dict]:
        query = (
            select(UbicacionUsuario)
            .where(UbicacionUsuario.id_usuario == id_usuario)
            .order_by(UbicacionUsuario.registrado_en.asc())
            .limit(limit)
        )
        result = await self.db.execute(query)
        locs = result.scalars().all()
        return [
            {
                "lat": loc.latitud,
                "lon": loc.longitud,
                "precision": loc.precision_m,
                "timestamp": loc.registrado_en.isoformat(),
                "id_lectura": loc.id_lectura
            }
            for loc in locs
        ]
