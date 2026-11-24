import pytest

@pytest.mark.asyncio
async def test_ingest_unauthorized(async_client):
    payload = {
        "dev_eui": "A84041000181A002",
        "temp_ambiente": 22.4,
        "humedad_ambiente": 55.0
    }
    # Petición sin cabecera X-Gateway-Token
    response = await async_client.post("/api/v1/ingesta", json=payload)
    assert response.status_code == 401
    assert response.json()["error_code"] == "UNAUTHORIZED_GATEWAY"

@pytest.mark.asyncio
async def test_ingest_direct_payload(async_client, gateway_headers):
    payload = {
        "dev_eui": "A84041000181A002",
        "temp_ambiente": 23.5,
        "humedad_ambiente": 62.0,
        "temp_termopar": 20.1,
        "humedad_suelo": 38.5,
        "ph_agua": 6.7,
        "rssi": -82.0,
        "snr": 9.0,
        "f_cnt": 101,
        "bateria_voltaje": 3.75,
        "medido_en": "2026-11-17T21:00:00Z"
    }
    response = await async_client.post("/api/v1/ingesta", json=payload, headers=gateway_headers)
    assert response.status_code == 201
    data = response.json()
    assert data["status"] in ["success", "duplicate_ignored"]
    assert data["dev_eui"] == "A84041000181A002"
    assert "id_nodo" in data

@pytest.mark.asyncio
async def test_ingest_wisgateos_payload(async_client, gateway_headers):
    import time
    unique_fcnt = int(time.time() * 1000) % 1000000
    # Formato nativo RAK7240CV2 WisGateOS con rxInfo y objeto anidado
    payload = {
        "deveui": "A84041000181A003",
        "fCnt": unique_fcnt,
        "time": "2026-11-17T21:05:00.000Z",
        "rxInfo": [
            {"rssi": -78.0, "snr": 10.5, "gatewayID": "ac1f09fffe012345"}
        ],
        "object": {
            "temp_ambiente": 25.1,
            "humedad_ambiente": 58.4,
            "soil_moisture": 42.0,
            "soil_temp": 19.8,
            "ph": 6.9,
            "battery": 3.80
        }
    }
    response = await async_client.post("/api/v1/ingesta", json=payload, headers=gateway_headers)
    assert response.status_code == 201
    data = response.json()
    assert data["dev_eui"] == "A84041000181A003"
    assert data["duplicado"] is False

@pytest.mark.asyncio
async def test_ingest_duplicate_deduplication(async_client, gateway_headers):
    import time
    dup_fcnt = (int(time.time() * 1000) % 1000000) + 500000
    # Enviar dos veces el mismo paquete con el mismo fCnt
    payload = {
        "dev_eui": "A84041000181A004",
        "temp_ambiente": 20.0,
        "humedad_ambiente": 50.0,
        "f_cnt": dup_fcnt
    }
    # Primera transmisión
    res1 = await async_client.post("/api/v1/ingesta", json=payload, headers=gateway_headers)
    assert res1.status_code == 201
    assert res1.json()["duplicado"] is False

    # Segunda transmisión (reintento del gateway)
    res2 = await async_client.post("/api/v1/ingesta", json=payload, headers=gateway_headers)
    assert res2.status_code == 201
    data2 = res2.json()
    assert data2["duplicado"] is True
    assert data2["status"] == "duplicate_ignored"
