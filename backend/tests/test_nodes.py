import pytest

@pytest.mark.asyncio
async def test_create_node_success(async_client):
    import time
    unique_suffix = f"{int(time.time() * 1000) % 100000000:08X}"
    test_eui = f"A8404100{unique_suffix}"
    payload = {
        "dev_eui": test_eui,
        "nombre": "Nodo Test Parcela Norte",
        "parcela": "Parcela-Norte-Pruebas",
        "activo": True
    }
    response = await async_client.post("/api/v1/nodos", json=payload)
    assert response.status_code == 201
    data = response.json()
    assert data["dev_eui"] == test_eui
    assert data["nombre"] == "Nodo Test Parcela Norte"
    assert "id_nodo" in data

@pytest.mark.asyncio
async def test_create_node_invalid_dev_eui(async_client):
    payload = {
        "dev_eui": "INVALID_EUI",
        "nombre": "Nodo Invalido",
        "parcela": "Parcela-Error",
        "activo": True
    }
    response = await async_client.post("/api/v1/nodos", json=payload)
    assert response.status_code == 422

@pytest.mark.asyncio
async def test_list_nodes(async_client):
    response = await async_client.get("/api/v1/nodos?limit=10&offset=0")
    assert response.status_code == 200
    data = response.json()
    assert "total" in data
    assert "nodos" in data
    assert isinstance(data["nodos"], list)
    assert data["limit"] == 10

@pytest.mark.asyncio
async def test_get_node_by_id(async_client):
    # Listar primero para obtener un ID válido
    list_res = await async_client.get("/api/v1/nodos")
    nodes = list_res.json()["nodos"]
    if nodes:
        node_id = nodes[0]["id_nodo"]
        response = await async_client.get(f"/api/v1/nodos/{node_id}")
        assert response.status_code == 200
        assert response.json()["id_nodo"] == node_id
    else:
        # Si no hay nodos, probar 404
        response = await async_client.get("/api/v1/nodos/999999")
        assert response.status_code == 404
