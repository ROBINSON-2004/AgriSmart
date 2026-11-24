import pytest
import uuid

@pytest.mark.asyncio
async def test_register_and_login_flow(async_client):
    username = f"testuser_{uuid.uuid4().hex[:8]}"
    password = "SecurePassword123!"

    # 1. Registro exitoso
    register_resp = await async_client.post(
        "/api/v1/auth/register",
        json={"username": username, "password": password, "nombre_completo": "Operador Agrícola"}
    )
    assert register_resp.status_code == 201, register_resp.text
    reg_data = register_resp.json()
    assert "access_token" in reg_data
    assert reg_data["user"]["username"] == username
    assert reg_data["token_type"] == "bearer"

    # 2. Intento de registro duplicado (debe fallar 400)
    dup_resp = await async_client.post(
        "/api/v1/auth/register",
        json={"username": username, "password": password}
    )
    assert dup_resp.status_code == 400

    # 3. Login con contraseña errónea (debe fallar 401)
    bad_login = await async_client.post(
        "/api/v1/auth/login",
        json={"username": username, "password": "WrongPassword!"}
    )
    assert bad_login.status_code == 401

    # 4. Login exitoso
    login_resp = await async_client.post(
        "/api/v1/auth/login",
        json={"username": username, "password": password}
    )
    assert login_resp.status_code == 200
    login_data = login_resp.json()
    assert "access_token" in login_data
    token = login_data["access_token"]

    # 5. Consultar /me con token válido
    me_resp = await async_client.get(
        "/api/v1/auth/me",
        headers={"Authorization": f"Bearer {token}"}
    )
    assert me_resp.status_code == 200
    assert me_resp.json()["username"] == username

@pytest.mark.asyncio
async def test_multi_device_concurrent_session(async_client):
    """
    Verifica que múltiples dispositivos puedan conectarse simultáneamente en entorno local sin internet.
    Al iniciar sesión en un segundo dispositivo (token B), el primer dispositivo (token A)
    continúa operando normalmente sin ser rechazado ni expulsado.
    """
    username = f"operator_{uuid.uuid4().hex[:8]}"
    password = "FieldPassword2026!"

    # Registro
    await async_client.post(
        "/api/v1/auth/register",
        json={"username": username, "password": password, "nombre_completo": "Sensor Operator"}
    )

    # Dispositivo A inicia sesión
    resp_a = await async_client.post(
        "/api/v1/auth/login",
        json={"username": username, "password": password}
    )
    assert resp_a.status_code == 200
    token_a = resp_a.json()["access_token"]

    # Dispositivo A realiza consulta válida
    me_a = await async_client.get(
        "/api/v1/auth/me",
        headers={"Authorization": f"Bearer {token_a}"}
    )
    assert me_a.status_code == 200

    # Dispositivo B inicia sesión con la misma cuenta
    resp_b = await async_client.post(
        "/api/v1/auth/login",
        json={"username": username, "password": password}
    )
    assert resp_b.status_code == 200
    token_b = resp_b.json()["access_token"]

    # Dispositivo B puede consultar exitosamente
    me_b = await async_client.get(
        "/api/v1/auth/me",
        headers={"Authorization": f"Bearer {token_b}"}
    )
    assert me_b.status_code == 200

    # Dispositivo A intenta consultar nuevamente -> Debe seguir funcionando perfectamente
    me_a_after = await async_client.get(
        "/api/v1/auth/me",
        headers={"Authorization": f"Bearer {token_a}"}
    )
    assert me_a_after.status_code == 200
    assert me_a_after.json()["username"] == username

@pytest.mark.asyncio
async def test_admin_and_user_readings(async_client):
    username = f"tech_{uuid.uuid4().hex[:8]}"
    reg = await async_client.post(
        "/api/v1/auth/register",
        json={"username": username, "password": "PasswordTech2026!", "nombre_completo": "Técnico Muestreo"}
    )
    token = reg.json()["access_token"]
    user_id = reg.json()["user"]["id_usuario"]

    # Registrar una lectura como ese usuario
    reading_resp = await async_client.post(
        "/api/v1/lecturas",
        headers={"Authorization": f"Bearer {token}"},
        json={
            "id_nodo": 1,
            "temp_ambiente": 25.0,
            "humedad_suelo": 50.0,
            "ph_agua": 6.5
        }
    )
    assert reading_resp.status_code == 201
    assert reading_resp.json()["id_usuario"] == user_id

    # Consultar datos en administración
    admin_users = await async_client.get("/api/v1/admin/users")
    assert admin_users.status_code == 200

    user_readings = await async_client.get(f"/api/v1/admin/users/{user_id}/lecturas")
    assert user_readings.status_code == 200
    assert user_readings.json()["total_lecturas"] >= 1
