from typing import List, Optional, Tuple
from sqlalchemy import select, func
from sqlalchemy.ext.asyncio import AsyncSession
from app.models.node import Nodo
from app.schemas.node import NodoCreate

class NodeRepository:
    def __init__(self, session: AsyncSession):
        self.session = session

    async def get_by_id(self, id_nodo: int) -> Optional[Nodo]:
        stmt = select(Nodo).where(Nodo.id_nodo == id_nodo)
        result = await self.session.execute(stmt)
        return result.scalar_one_or_none()

    async def get_by_dev_eui(self, dev_eui: str) -> Optional[Nodo]:
        stmt = select(Nodo).where(Nodo.dev_eui == dev_eui.upper())
        result = await self.session.execute(stmt)
        return result.scalar_one_or_none()

    async def list_nodes(
        self,
        limit: int = 50,
        offset: int = 0,
        activo: Optional[bool] = None,
        parcela: Optional[str] = None
    ) -> Tuple[List[Nodo], int]:
        # Consulta base
        stmt = select(Nodo)
        count_stmt = select(func.count(Nodo.id_nodo))

        if activo is not None:
            stmt = stmt.where(Nodo.activo == activo)
            count_stmt = count_stmt.where(Nodo.activo == activo)

        if parcela:
            stmt = stmt.where(Nodo.parcela.ilike(f"%{parcela}%"))
            count_stmt = count_stmt.where(Nodo.parcela.ilike(f"%{parcela}%"))

        # Obtener conteo total
        total_res = await self.session.execute(count_stmt)
        total = total_res.scalar_one()

        # Obtener página ordenada
        stmt = stmt.order_by(Nodo.id_nodo.asc()).offset(offset).limit(limit)
        result = await self.session.execute(stmt)
        nodes = list(result.scalars().all())

        return nodes, total

    async def create(self, node_in: NodoCreate) -> Nodo:
        node = Nodo(
            dev_eui=node_in.dev_eui.upper(),
            nombre=node_in.nombre,
            parcela=node_in.parcela,
            activo=node_in.activo
        )
        self.session.add(node)
        await self.session.flush()
        await self.session.refresh(node)
        return node

    async def update(self, node: Nodo, data: dict) -> Nodo:
        for key, value in data.items():
            if value is not None and hasattr(node, key):
                setattr(node, key, value)
        self.session.add(node)
        await self.session.flush()
        await self.session.refresh(node)
        return node
