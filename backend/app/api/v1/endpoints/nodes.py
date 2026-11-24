from typing import Optional
from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.ext.asyncio import AsyncSession
from app.api.deps import get_pagination_params
from app.core.database import get_db
from app.schemas.node import NodoCreate, NodoListResponse, NodoResponse, NodoUpdate
from app.services.node_service import NodeService

router = APIRouter()

@router.get(
    "",
    response_model=NodoListResponse,
    summary="Listar nodos registrados",
    description="Obtiene el listado paginado de nodos sensores instalados en las parcelas agrícolas."
)
async def listar_nodos(
    activo: Optional[bool] = Query(None, description="Filtrar por estado activo/inactivo"),
    parcela: Optional[str] = Query(None, description="Filtrar por nombre o código de parcela"),
    pagination: dict = Depends(get_pagination_params),
    db: AsyncSession = Depends(get_db)
):
    service = NodeService(db)
    nodes, total = await service.list_nodes(
        limit=pagination["limit"],
        offset=pagination["offset"],
        activo=activo,
        parcela=parcela
    )
    return NodoListResponse(
        total=total,
        limit=pagination["limit"],
        offset=pagination["offset"],
        nodos=[NodoResponse.model_validate(n) for n in nodes]
    )

@router.post(
    "",
    response_model=NodoResponse,
    status_code=status.HTTP_201_CREATED,
    summary="Registrar un nuevo nodo",
    description="Registra manualmente un nuevo nodo LoRaWAN en la plataforma con su DevEUI y parcela asignada."
)
async def registrar_nodo(
    node_in: NodoCreate,
    db: AsyncSession = Depends(get_db)
):
    service = NodeService(db)
    new_node = await service.register_node(node_in)
    return NodoResponse.model_validate(new_node)

@router.get(
    "/{id}",
    response_model=NodoResponse,
    summary="Consultar información de un nodo",
    description="Consulta la ficha técnica y estado de un nodo específico a partir de su ID numérico interno."
)
async def consultar_nodo(
    id: int,
    db: AsyncSession = Depends(get_db)
):
    service = NodeService(db)
    node = await service.get_node_by_id(id)
    return NodoResponse.model_validate(node)

@router.put(
    "/{id}",
    response_model=NodoResponse,
    summary="Actualizar información de un nodo",
    description="Modifica el nombre, parcela o estado activo/inactivo de un nodo registrado."
)
async def actualizar_nodo(
    id: int,
    node_in: NodoUpdate,
    db: AsyncSession = Depends(get_db)
):
    service = NodeService(db)
    updated = await service.update_node(id, node_in)
    return NodoResponse.model_validate(updated)
