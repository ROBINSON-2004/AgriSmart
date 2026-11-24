# Manual Técnico de la Plataforma IoT AgriSmart
## Arquitectura, Despliegue Offline, Protocolos y Referencia de Ingeniería

**Versión**: 1.0.0 (Release de Producción)  
**Fecha**: 17 de Noviembre de 2026  
**Stack**: Ubuntu Server, Docker & Docker Compose, PostgreSQL 16, Python 3.11 / FastAPI, Flutter 3.44 (Android APK), Gateway LoRaWAN RAK7240CV2, Nodos Sensores ESP32  
**Entorno de Operación**: Red Local Aislada (LAN / Wi-Fi Local Air-Gapped, Sin Conexión a Internet)

---

## 1. Arquitectura General del Sistema

AgriSmart implementa una arquitectura distribuida desacoplada en 5 capas diseñada para garantizar alta resiliencia, cero fuga de telemetría y operatividad autónoma en parcelas agrícolas:

```
[ SENSORES DE CAMPO ]
  Temp/Hum Ambiente (SHT31 / DHT22)
  Temp Suelo (Termopar MAX6675/MAX31855)
  Humedad de Suelo (Capacitivo / RS485)
  pH de Agua de Riego (Sonda Analógica)
  Voltaje de Batería (Divisor ADC)
             │
             ▼
[ NODOS ESP32 (Transmisores LoRaWAN) ]
  Empaquetado binario de 12 bytes (>hHhHHH)
  Frecuencia: AU915 Sub-banda 2 (916.8 - 918.2 MHz, Ch 8-15)
  Ciclo de bajo consumo: Deep-Sleep (< 25 µA) cada 15 min
             │  (RF LoRaWAN)
             ▼
[ GATEWAY RAK7240CV2 (WisGateOS 2.x / 1.x) ]
  SX1302 Concentrador Dual de 16 Canales
  Built-in Network Server (BNS) Offline
  Decodificador JavaScript integrado
  HTTP Webhook Push a LAN
             │  (HTTP POST / Token X-Gateway-Token)
             ▼
[ SERVIDOR UBUNTU OFFLINE (Docker Compose) ]
  Contenedor Backend: FastAPI / Python 3.11 / SQLAlchemy 2.0 (Uvicorn)
  Contenedor DB: PostgreSQL 16 Alpine (campamento_agro_db)
  Red interna aislada (172.28.0.0/16)
  Persistencia en volumen físico con WAL y checkpoints
             ▲
             │  (REST API / Wi-Fi LAN / Cleartext HTTP)
[ CLIENTE MÓVIL FLUTTER (Android APK) ]
  App nativa Flutter con Material 3
  Configuración dinámica de IP y Puerto en caliente
  Persistencia local SharedPreferences
  Visualización en tiempo real, histórico y gráficas FL Chart
```

---

## 2. Estructura del Código y Repositorio

```
AgriSmart/
├── .env                              # Variables de entorno activas de producción
├── .env.example                      # Plantilla documentada de variables de entorno
├── docker-compose.yml                # Orquestación de servicios (FastAPI + PostgreSQL 16)
├── backend/
│   ├── Dockerfile                    # Dockerfile con soporte de wheelhouse offline
│   ├── requirements.txt              # Dependencias de Python fijadas (pinned)
│   ├── wheelhouse/                   # 50 archivos .whl para instalación sin internet
│   ├── alembic.ini                   # Configuración de migraciones
│   ├── alembic/                      # Historial de versiones y esquemas de base de datos
│   └── app/
│       ├── main.py                   # Punto de entrada FastAPI, CORS, docs offline
│       ├── static/docs/              # Activos Swagger UI empaquetados localmente
│       ├── core/                     # config, database (asyncpg pool), logging, security
│       ├── models/                   # Modelos ORM: node.py, reading.py
│       ├── schemas/                  # Validación Pydantic v2: node, reading, ingest, stats
│       ├── repositories/             # Capa de acceso a datos con deduplicación e índices
│       ├── services/                 # Lógica de negocio y auto-aprovisionamiento concurrente
│       └── api/v1/                   # Endpoints: ingest, nodes, readings, stats
├── database/
│   ├── config/postgresql.conf        # Configuración afinada de memoria y WAL
│   └── init/01_init_schema.sql       # Script de inicialización automatizada en primer arranque
├── docker_images_bundle/
│   ├── agrismart-docker-images.tar.gz       # Bundle de imágenes Docker (232 MB)
│   └── agrismart-docker-images.tar.gz.sha256 # Checksum de verificación de integridad
├── gateway/
│   ├── payload_decoders/agrismart_decoder.js # Decodificador dual para WisGateOS 1.x / 2.x
│   └── config/guia_configuracion_rak7240.md  # Manual paso a paso para RAK7240CV2
├── mobile/
│   ├── pubspec.yaml                  # Dependencias de Flutter (Dio, Provider, FL Chart)
│   ├── android/                      # Configuración nativa Android y NetworkSecurityConfig
│   └── lib/                          # Código fuente Flutter (arquitectura modular)
├── release/
│   └── apk/
│       ├── agrismart-release-v1.0.0.apk        # APK de producción compilado (51 MB)
│       └── agrismart-release-v1.0.0.apk.sha256 # Suma SHA-256 del instalador móvil
└── scripts/
    ├── start.sh / stop.sh / restart.sh / status.sh  # Control de ciclo de vida del stack
    ├── backup_db.sh / restore_db.sh                 # Respaldo y recuperación de desastres
    ├── agrismart.service                            # Servicio nativo systemd para host boot
    ├── install_offline.sh                           # Instalador desatendido desde cero
    └── offline/                                     # Scripts para empaquetado y carga USB
```

---

## 3. Especificación del Payload LoRaWAN y Decodificación

Para maximizar la autonomía de las baterías de los nodos ESP32 y cumplir el estándar LoRaWAN (Time-on-Air mínimo), el payload binario se empaqueta en exactamente **12 bytes** en orden Big-Endian:

### Estructura de Bytes (`>hHhHHH`)

| Byte Offset | Campo | Tipo de Dato | Escala / Divisor | Rango Físico | Valor Centinela (Error) |
| :---: | :--- | :---: | :---: | :---: | :---: |
| `0 - 1` | `temp_ambiente` | `int16` (signed) | `/ 100.0` | -40.00 °C a +85.00 °C | `0x7FFF` (+327.67) |
| `2 - 3` | `humedad_ambiente` | `uint16` | `/ 100.0` | 0.00 % a 100.00 % | `0xFFFF` (655.35) |
| `4 - 5` | `temp_termopar` | `int16` (signed) | `/ 10.0` | -200.0 °C a +1350.0 °C | `0x7FFF` (+3276.7) |
| `6 - 7` | `humedad_suelo` | `uint16` | `/ 100.0` | 0.00 % a 100.00 % | `0xFFFF` (655.35) |
| `8 - 9` | `ph_agua` | `uint16` | `/ 100.0` | 0.00 a 14.00 pH | `0xFFFF` (655.35) |
| `10 - 11` | `bateria_voltaje` | `uint16` | `/ 1000.0` | 0.000 V a 5.000 V | `0x0000` (0.000) |

> **Metadatos RF**: El `rssi` (dBm) y `snr` (dB) no se transmiten por el ESP32; son capturados directamente por el concentrador SX1302 del gateway e inyectados en el campo `rxInfo` del webhook.

---

## 4. Base de Datos PostgreSQL 16 (`campamento_agro_db`)

El esquema de base de datos se aloja bajo el schema dedicado `agrismart` para aislar los objetos del esquema público predeterminado:

```mermaid
erDiagram
    nodos ||--o{ lecturas_sensores : "1 a muchos"
    nodos {
        int id_nodo PK "SERIAL"
        varchar dev_eui UK "16 hex"
        varchar nombre "Etiqueta"
        varchar parcela "Código Parcela"
        boolean activo "Estado Operativo"
        timestamp creado_en "UTC"
    }
    lecturas_sensores {
        bigint id_lectura PK "BIGSERIAL"
        int id_nodo FK "Ref nodos.id_nodo"
        numeric temp_ambiente "°C"
        numeric humedad_ambiente "%"
        numeric temp_termopar "°C"
        numeric humedad_suelo "%"
        numeric ph_agua "pH"
        numeric rssi "dBm"
        numeric snr "dB"
        numeric bateria_voltaje "V"
        int f_cnt "Frame Counter"
        timestamp medido_en "Timestamp Sensor"
        timestamp registrado_en "Timestamp Servidor"
    }
```

### Índices de Alto Rendimiento Implementados
1. `idx_lecturas_nodo_registrado`: `(id_nodo, registrado_en DESC)` $\rightarrow$ Acelera las consultas históricas paginadas de la app Flutter.
2. `idx_lecturas_nodo_medido`: `(id_nodo, medido_en DESC)` $\rightarrow$ Optimiza el ordenamiento cronológico real de mediciones.
3. `idx_lecturas_dedup_fcnt`: `(id_nodo, f_cnt)` $\rightarrow$ Garantiza deduplicación instantánea en O(1).

---

## 5. Referencia de la API REST Backend

Base URL en LAN: `http://<IP_SERVIDOR_UBUNTU>:8000/api/v1`

### 1. Ingesta de Telemetría (Gateway Webhook)
- **Método / Ruta**: `POST /api/v1/ingesta`
- **Cabeceras**: `X-Gateway-Token: AgriSmart_Gateway_Secret_2026`, `Content-Type: application/json`
- **Cuerpo (JSON)**: Compatible con formato directo o formato WisGateOS 2.0 / ChirpStack uplink.
- **Respuestas**:
  - `201 Created`: Telemetría almacenada exitosamente (`duplicado: false`).
  - `200 OK`: Trama duplicada descartada por deduplicación (`duplicado: true`).
  - `401 Unauthorized`: Token de gateway inválido o ausente.
  - `422 Unprocessable`: DevEUI malformado o JSON incompleto.

### 2. Gestión de Nodos Sensores
- `GET /api/v1/nodos`: Lista de nodos paginada con filtros (`?activo=true&parcela=Sector-A&limit=50&offset=0`).
- `GET /api/v1/nodos/{id}`: Ficha técnica del nodo por ID interno.
- `POST /api/v1/nodos`: Registro manual de un nodo de campo.
- `PUT /api/v1/nodos/{id}`: Actualización de nombre, parcela o estado operativo.

### 3. Consulta de Mediciones Agroambientales
- `GET /api/v1/lecturas/{id_nodo}`: Histórico de mediciones con filtros opcionales de rango temporal (`?fecha_desde=...&fecha_hasta=...`).
- `GET /api/v1/lecturas/{id_nodo}/ultima`: Última medición disponible con estado de batería y calidad de radio LoRa.

### 4. Motor Estadístico
- `GET /api/v1/estadisticas/{id_nodo}`: Agregaciones SQL instantáneas (mínimos, máximos, promedios y conteos) para todas las variables ambientales en un rango de fechas.

### 5. Diagnóstico y Salud
- `GET /health`: Estado del contenedor backend, conectividad con PostgreSQL y tiempo de actividad (uptime).
- `GET /docs`: Documentación interactiva Swagger UI servida **100% offline** desde activos locales sin requerir conexión a internet.

---

## 6. Procedimiento de Respaldo y Recuperación (Disaster Recovery)

### Respaldo Automatizado
Ejecutar:
```bash
./scripts/backup_db.sh
```
- Realiza `pg_dump` en formato binario comprimido (`-F c -b -v`).
- Genera automáticamente un archivo de suma de verificación SHA-256 (`.dump.sha256`).
- Aplica rotación automática eliminando copias de más de 30 días.

### Restauración
Ejecutar (modo interactivo con confirmación):
```bash
./scripts/restore_db.sh campamento_agro_db_YYYYMMDD_HHMMSS.dump
```
O modo no interactivo (para scripts de automatización):
```bash
FORCE=1 ./scripts/restore_db.sh campamento_agro_db_YYYYMMDD_HHMMSS.dump
```
- Valida la integridad del archivo mediante el checksum SHA-256 antes de tocar la base de datos.
- Termina ordenadamente las conexiones concurrentes activas.
- Ejecuta `pg_restore --clean --if-exists` reconstruyendo tablas, llaves, secuencias e índices.
