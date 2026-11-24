#!/usr/bin/env python3
"""
Prueba de Integración Extremo a Extremo (E2E)
ESP32 (Simulación Binaria) -> Gateway Decoder -> Webhook FastAPI -> PostgreSQL 16
"""

import os
import sys
import struct
import httpx
import json
import psycopg2

GATEWAY_URL = os.getenv("GATEWAY_URL", "http://localhost:8000/api/v1/ingesta")
GATEWAY_TOKEN = os.getenv("GATEWAY_WEBHOOK_TOKEN", "AgriSmart_Gateway_Secret_2026")
DB_HOST = os.getenv("POSTGRES_HOST", "postgres_db" if os.path.exists("/.dockerenv") else "localhost")
DB_PORT = int(os.getenv("POSTGRES_PORT", "5432"))
DB_NAME = os.getenv("POSTGRES_DB", "campamento_agro_db")
DB_USER = os.getenv("POSTGRES_USER", "agrismart_admin")
DB_PASS = os.getenv("POSTGRES_PASSWORD", "AgriSmart_SecurePass_2026!")

def encode_esp32_payload(temp_amb, hum_amb, temp_term, hum_suelo, ph, vbat):
    """
    Simula la función del firmware C++ en el ESP32:
    Empaqueta las variables en 12 bytes Big-Endian.
    """
    # Escalar
    raw_temp_amb = int(round(temp_amb * 100)) if temp_amb is not None else 0x7FFF
    raw_hum_amb = int(round(hum_amb * 100)) if hum_amb is not None else 0xFFFF
    raw_temp_term = int(round(temp_term * 10)) if temp_term is not None else 0x7FFF
    raw_hum_suelo = int(round(hum_suelo * 100)) if hum_suelo is not None else 0xFFFF
    raw_ph = int(round(ph * 100)) if ph is not None else 0xFFFF
    raw_vbat = int(round(vbat * 1000)) if vbat is not None else 0xFFFF

    # struct '>hHhHHH'
    # > = Big-endian
    # h = int16 (signed)
    # H = uint16 (unsigned)
    payload_bytes = struct.pack(
        ">hHhHHH",
        raw_temp_amb,
        raw_hum_amb,
        raw_temp_term,
        raw_hum_suelo,
        raw_ph,
        raw_vbat
    )
    return payload_bytes

def decode_payload_python(payload_bytes):
    """
    Equivalente exacto del decoder JavaScript ejecutado en el gateway
    """
    raw_temp_amb, raw_hum_amb, raw_temp_term, raw_hum_suelo, raw_ph, raw_vbat = struct.unpack(
        ">hHhHHH",
        payload_bytes
    )
    
    return {
        "temp_ambiente": round(raw_temp_amb / 100.0, 2) if raw_temp_amb != 0x7FFF else None,
        "humedad_ambiente": round(raw_hum_amb / 100.0, 2) if raw_hum_amb != 0xFFFF else None,
        "temp_termopar": round(raw_temp_term / 10.0, 1) if raw_temp_term != 0x7FFF else None,
        "humedad_suelo": round(raw_hum_suelo / 100.0, 2) if raw_hum_suelo != 0xFFFF else None,
        "ph_agua": round(raw_ph / 100.0, 2) if raw_ph != 0xFFFF else None,
        "bateria_voltaje": round(raw_vbat / 1000.0, 2) if raw_vbat != 0xFFFF else None
    }

def main():
    print("======================================================================")
    print("      PRUEBA DE INTEGRACIÓN E2E: ESP32 -> GATEWAY -> FASTAPI -> PG    ")
    print("======================================================================")

    # 1. Definición de variables del sensor
    t_amb = 24.50
    h_amb = 65.20
    t_term = 21.5
    h_suelo = 34.80
    ph = 6.85
    vbat = 3.82

    dev_eui = "A8404100E2B80002"
    f_cnt = 501
    rssi = -78.5
    snr = 9.2

    # 2. Empaquetamiento binario (ESP32)
    binary_payload = encode_esp32_payload(t_amb, h_amb, t_term, h_suelo, ph, vbat)
    hex_payload = binary_payload.hex().upper()
    print(f"[1] Payload binario generado (ESP32): {len(binary_payload)} bytes")
    print(f"    HEX: {hex_payload}")

    # 3. Decodificación simulada en Gateway (WisGateOS 2)
    decoded_object = decode_payload_python(binary_payload)
    print(f"[2] Objeto decodificado por el Gateway:")
    print(json.dumps(decoded_object, indent=4))

    # 4. Construcción del Webhook JSON emitido por WisGateOS 2
    webhook_json = {
        "deveui": dev_eui,
        "fCnt": f_cnt,
        "time": "2026-11-17T22:25:00.000Z",
        "rxInfo": [
            {
                "gatewayID": "ac1f09fffe012345",
                "rssi": rssi,
                "snr": snr
            }
        ],
        "object": decoded_object
    }

    # 5. Envío HTTP POST Webhook hacia FastAPI
    headers = {
        "Content-Type": "application/json",
        "X-Gateway-Token": GATEWAY_TOKEN
    }
    print(f"\n[3] Enviando HTTP Webhook hacia: {GATEWAY_URL}")
    response = httpx.post(GATEWAY_URL, json=webhook_json, headers=headers)
    
    print(f"    Código HTTP: {response.status_code}")
    print(f"    Respuesta: {response.text}")
    assert response.status_code == 201, f"Error en endpoint: {response.status_code}"
    resp_data = response.json()
    assert resp_data["status"] == "success"
    id_lectura = resp_data["id_lectura"]
    print(f"[✓] Webhook procesado exitosamente. ID de Lectura asignado: {id_lectura}")

    # 6. Comprobación física directa en PostgreSQL
    print(f"\n[4] Consultando directamente PostgreSQL ({DB_NAME})...")
    conn = psycopg2.connect(
        host=DB_HOST,
        port=DB_PORT,
        dbname=DB_NAME,
        user=DB_USER,
        password=DB_PASS
    )
    cursor = conn.cursor()
    cursor.execute("""
        SELECT l.id_lectura, n.dev_eui, l.temp_ambiente, l.humedad_ambiente, 
               l.temp_termopar, l.humedad_suelo, l.ph_agua, l.rssi, l.snr, 
               l.bateria_voltaje, l.f_cnt, l.registrado_en, l.medido_en
        FROM agrismart.lecturas_sensores l
        JOIN agrismart.nodos n ON l.id_nodo = n.id_nodo
        WHERE l.id_lectura = %s;
    """, (id_lectura,))
    
    row = cursor.fetchone()
    cursor.close()
    conn.close()

    assert row is not None, "El registro no se encontró en la base de datos."
    print("[✓] Registro verificado físicamente en PostgreSQL:")
    print(f"    - ID Lectura:        {row[0]}")
    print(f"    - DevEUI:            {row[1]}")
    print(f"    - Temp. Ambiente:    {row[2]} °C (Esperado: {t_amb})")
    print(f"    - Humedad Ambiente:  {row[3]} %  (Esperado: {h_amb})")
    print(f"    - Temp. Termopar:    {row[4]} °C (Esperado: {t_term})")
    print(f"    - Humedad Suelo:     {row[5]} %  (Esperado: {h_suelo})")
    print(f"    - pH Agua:           {row[6]}    (Esperado: {ph})")
    print(f"    - RSSI:              {row[7]} dBm")
    print(f"    - SNR:               {row[8]} dB")
    print(f"    - Batería:           {row[9]} V")
    print(f"    - Frame Counter:     {row[10]}")
    print(f"    - Registrado En:     {row[11]}")
    print(f"    - Medido En:         {row[12]}")

    print("\n======================================================================")
    print("      CRITERIO DE ACEPTACIÓN CUMPLIDO: TELEMETRÍA PERSISTIDA EN PG    ")
    print("======================================================================")

if __name__ == "__main__":
    main()
