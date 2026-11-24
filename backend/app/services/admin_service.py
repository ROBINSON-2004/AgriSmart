from datetime import datetime
from typing import List, Optional, Tuple
from fastapi import HTTPException, status
from sqlalchemy import func, select, desc
from sqlalchemy.ext.asyncio import AsyncSession
from app.models.node import Nodo
from app.models.reading import LecturaSensor
from app.models.user import Usuario
from app.schemas.admin import AdminUserListItem, AdminOverviewStats, AdminUserCreate
from app.core.security import hash_password

class AdminService:
    def __init__(self, db: AsyncSession):
        self.db = db

    async def get_overview_stats(self) -> AdminOverviewStats:
        # Total usuarios y activos
        users_query = select(
            func.count(Usuario.id_usuario).label("total"),
            func.count(Usuario.id_usuario).filter(Usuario.activo == True).label("activos"),
            func.count(Usuario.id_usuario).filter(Usuario.session_id.isnot(None)).label("conectados")
        )
        res_users = await self.db.execute(users_query)
        tot_u, act_u, con_u = res_users.one()

        # Nodos
        nodes_count = await self.db.scalar(select(func.count(Nodo.id_nodo)))

        # Total lecturas totales y lecturas por usuarios
        total_readings = await self.db.scalar(select(func.count(LecturaSensor.id_lectura)))
        user_readings = await self.db.scalar(
            select(func.count(LecturaSensor.id_lectura)).where(LecturaSensor.id_usuario.isnot(None))
        )
        geo_readings = await self.db.scalar(
            select(func.count(LecturaSensor.id_lectura)).where(LecturaSensor.latitud.isnot(None))
        )

        return AdminOverviewStats(
            total_usuarios=tot_u or 0,
            usuarios_activos=act_u or 0,
            sesiones_conectadas=con_u or 0,
            total_lecturas_usuarios=user_readings or 0,
            total_muestras_georeferenciadas=geo_readings or 0,
            total_nodos=nodes_count or 0,
            total_lecturas_totales=total_readings or 0
        )

    async def list_users_with_stats(self) -> List[AdminUserListItem]:
        # Subquery para estadísticas de lecturas por usuario
        stats_sub = (
            select(
                LecturaSensor.id_usuario,
                func.count(LecturaSensor.id_lectura).label("total_lecturas"),
                func.max(LecturaSensor.registrado_en).label("ultima_lectura")
            )
            .where(LecturaSensor.id_usuario.isnot(None))
            .group_by(LecturaSensor.id_usuario)
            .subquery()
        )

        query = (
            select(
                Usuario,
                func.coalesce(stats_sub.c.total_lecturas, 0).label("total_lecturas"),
                stats_sub.c.ultima_lectura
            )
            .outerjoin(stats_sub, Usuario.id_usuario == stats_sub.c.id_usuario)
            .order_by(Usuario.id_usuario.asc())
        )

        result = await self.db.execute(query)
        items: List[AdminUserListItem] = []
        for row in result.all():
            u, count_l, last_d = row
            items.append(
                AdminUserListItem(
                    id_usuario=u.id_usuario,
                    username=u.username,
                    nombre_completo=u.nombre_completo,
                    activo=u.activo,
                    tiene_sesion_activa=bool(u.session_id),
                    total_lecturas=count_l,
                    ultima_lectura=last_d,
                    creado_en=u.creado_en
                )
            )
        return items

    async def get_user_readings(
        self,
        id_usuario: int,
        limit: int = 50,
        offset: int = 0,
        fecha_desde: Optional[datetime] = None,
        fecha_hasta: Optional[datetime] = None
    ) -> Tuple[Optional[Usuario], List[LecturaSensor], int, dict]:
        if id_usuario == 0:
            user = None
            query = select(LecturaSensor).where(LecturaSensor.id_usuario.isnot(None))
            count_query = select(func.count(LecturaSensor.id_lectura)).where(LecturaSensor.id_usuario.isnot(None))
            avg_query = select(
                func.avg(LecturaSensor.temp_ambiente).label("avg_temp"),
                func.avg(LecturaSensor.humedad_suelo).label("avg_suelo"),
                func.avg(LecturaSensor.ph_agua).label("avg_ph")
            ).where(LecturaSensor.id_usuario.isnot(None))
        else:
            user = await self.db.get(Usuario, id_usuario)
            if not user:
                raise HTTPException(status_code=404, detail="Usuario no encontrado.")

            query = select(LecturaSensor).where(LecturaSensor.id_usuario == id_usuario)
            count_query = select(func.count(LecturaSensor.id_lectura)).where(LecturaSensor.id_usuario == id_usuario)
            avg_query = select(
                func.avg(LecturaSensor.temp_ambiente).label("avg_temp"),
                func.avg(LecturaSensor.humedad_suelo).label("avg_suelo"),
                func.avg(LecturaSensor.ph_agua).label("avg_ph")
            ).where(LecturaSensor.id_usuario == id_usuario)
        avg_res = await self.db.execute(avg_query)
        a_temp, a_suelo, a_ph = avg_res.one()

        total = await self.db.scalar(count_query) or 0

        promedios = {
            "temp_ambiente": round(float(a_temp), 2) if a_temp is not None else None,
            "humedad_suelo": round(float(a_suelo), 2) if a_suelo is not None else None,
            "ph_agua": round(float(a_ph), 2) if a_ph is not None else None,
        }

        query = query.order_by(desc(LecturaSensor.registrado_en)).limit(limit).offset(offset)
        result = await self.db.execute(query)
        readings = list(result.scalars().all())

        return user, readings, total, promedios

    async def create_user_admin(self, user_in: AdminUserCreate) -> Usuario:
        clean_user = user_in.username.strip().lower()
        existing = await self.db.scalar(select(Usuario).where(Usuario.username == clean_user))
        if existing:
            raise HTTPException(status_code=400, detail="El nombre de usuario ya existe.")

        u = Usuario(
            username=clean_user,
            hashed_password=hash_password(user_in.password),
            nombre_completo=user_in.nombre_completo.strip() if user_in.nombre_completo else None,
            activo=True
        )
        self.db.add(u)
        await self.db.commit()
        await self.db.refresh(u)
        return u

    async def toggle_user_status(self, id_usuario: int, activo: bool) -> Usuario:
        user = await self.db.get(Usuario, id_usuario)
        if not user:
            raise HTTPException(status_code=404, detail="Usuario no encontrado.")
        user.activo = activo
        if not activo:
            # Si se desactiva, cerrar su sesión inmediatamente
            user.session_id = None
        await self.db.commit()
        await self.db.refresh(user)
        return user

    async def revoke_user_session(self, id_usuario: int) -> Usuario:
        user = await self.db.get(Usuario, id_usuario)
        if not user:
            raise HTTPException(status_code=404, detail="Usuario no encontrado.")
        user.session_id = None
        await self.db.commit()
        await self.db.refresh(user)
        return user
