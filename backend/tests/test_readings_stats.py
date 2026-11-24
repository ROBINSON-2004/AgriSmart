import pytest

@pytest.mark.asyncio
async def test_get_historical_readings_and_latest(async_client, gateway_headers):
    import time
    ts = int(time.time() * 1000)
    dev_eui = f"A840{(ts % 1000000000000):012X}"[:16]
    payload = {
        "dev_eui": dev_eui,
        "temp_ambiente": 27.5,
        "humedad_ambiente": 70.0,
        "humedad_suelo": 45.0,
        "f_cnt": (ts % 10000)
    }
    ingest_res = await async_client.post("/api/v1/ingesta", json=payload, headers=gateway_headers)
    assert ingest_res.status_code == 201
    id_nodo = ingest_res.json()["id_nodo"]

    # 2. Consultar última lectura
    latest_res = await async_client.get(f"/api/v1/lecturas/{id_nodo}/ultima")
    assert latest_res.status_code == 200
    latest_data = latest_res.json()
    assert latest_data["id_nodo"] == id_nodo
    assert latest_data["temp_ambiente"] == 27.5

    # 3. Consultar lecturas históricas
    hist_res = await async_client.get(f"/api/v1/lecturas/{id_nodo}?limit=10&offset=0")
    assert hist_res.status_code == 200
    hist_data = hist_res.json()
    assert hist_data["total"] >= 1
    assert len(hist_data["lecturas"]) >= 1

@pytest.mark.asyncio
async def test_get_node_statistics(async_client, gateway_headers):
    import time
    ts = int(time.time() * 1000) + 12345
    dev_eui = f"A840{(ts % 1000000000000):012X}"[:16]
    # Insertar dos lecturas con valores conocidos
    for i, temp in enumerate([20.0, 30.0]):
        payload = {
            "dev_eui": dev_eui,
            "temp_ambiente": temp,
            "humedad_ambiente": 50.0 + i * 10,
            "f_cnt": (ts % 10000) + i
        }
        await async_client.post("/api/v1/ingesta", json=payload, headers=gateway_headers)

    # Obtener ID del nodo
    node_res = await async_client.get("/api/v1/nodos?limit=100")
    nodes = node_res.json()["nodos"]
    target_node = next((n for n in nodes if n["dev_eui"] == dev_eui), None)
    assert target_node is not None

    stats_res = await async_client.get(f"/api/v1/estadisticas/{target_node['id_nodo']}")
    assert stats_res.status_code == 200
    data = stats_res.json()
    assert data["total_lecturas"] >= 2
    temp_stats = data["metricas"]["temp_ambiente"]
    assert temp_stats["min"] == 20.0
    assert temp_stats["max"] == 30.0
    assert temp_stats["avg"] == 25.0
    assert temp_stats["conteo"] >= 2
