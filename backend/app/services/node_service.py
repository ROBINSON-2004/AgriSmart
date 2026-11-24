from typing import List, Optional, Tuple
from sqlalchemy.ext.asyncio import AsyncSession
from app.core.exceptions import NodeNotFoundException, AgriSmartException
from app.models.node import Nodo
from app.repositories.node_repository import NodeRepository
from app.schemas.node import NodoCreate, NodoUpdate

class NodeService:
    def __init__(self, session: AsyncSession):
        self.repo = NodeRepository(session)

    async def get_node_by_id(self, id_nodo: int) -> Nodo:
        node = await self.repo.get_by_id(id_nodo)
        if not node:
            raise NodeNotFoundException(id_nodo)
        return node

    async def get_node_by_dev_eui(self, dev_eui: str) -> Optional[Nodo]:
        return await self.repo.get_by_dev_eui(dev_eui)

    async def list_nodes(
        self,
        limit: int = 50,
        offset: int = 0,
        activo: Optional[bool] = None,
        parcela: Optional[str] = None
    ) -> Tuple[List[Nodo], int]:
        return await self.repo.list_nodes(limit, offset, activo, parcela)

    async def register_node(self, node_in: NodoCreate) -> Nodo:
        existing = await self.repo.get_by_dev_eui(node_in.dev_eui)
        if existing:
            raise AgriSmartException(
                status_code=400,
                detail=f"Ya existe un nodo registrado con el DevEUI: {node_in.dev_eui}",
                error_code="NODE_ALREADY_EXISTS"
            )
        return await self.repo.create(node_in)

    async def update_node(self, id_nodo: int, node_in: NodoUpdate) -> Nodo:
        node = await self.get_node_by_id(id_nodo)
        return await self.repo.update(node, node_in.model_dump(exclude_unset=True))
