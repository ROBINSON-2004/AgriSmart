# MANUAL TÉCNICO DE LA PLATAFORMA AGROAMBIENTAL IOT AGRISMART
## Arquitectura, Componentes, Protocolos, Modelos y Despliegue Offline

---

**Proyecto**: AgriSmart IoT  
**Versión del Sistema**: 1.0.0 (Release Producción)  
**Fecha de Publicación**: 17 de Noviembre de 2026  
**Entorno Operativo**: Red Local Aislada (LAN / Wi-Fi Air-Gapped, 100% Sin Conexión a Internet)  
**Autoría**: Equipo de Arquitectura de Software, DevOps e Integración IoT  

---

## ÍNDICE GENERAL

1. [Arquitectura General del Sistema](#1-arquitectura-general-del-sistema)
2. [Diagrama de Componentes](#2-diagrama-de-componentes)
3. [Tecnologías Utilizadas y Justificación](#3-tecnologías-utilizadas-y-justificación)
4. [Estructura del Proyecto y Directorios](#4-estructura-del-proyecto-y-directorios)
5. [Modelo de Base de Datos y Esquema Físico](#5-modelo-de-base-de-datos-y-esquema-físico)
6. [Diccionario de Datos Exhaustivo](#6-diccionario-de-datos-exhaustivo)
7. [Especificación Detallada de la API REST](#7-especificación-detallada-de-la-api-rest)
8. [Configuración del Gateway LoRaWAN RAK7240CV2](#8-configuración-del-gateway-lorawan-rak7240cv2)
9. [Especificación del Payload y Decoder JavaScript](#9-especificación-del-payload-y-decoder-javascript)
10. [Instalación y Configuración de Docker y Docker Compose](#10-instalación-y-configuración-de-docker-y-docker-compose)
11. [Instalación y Afinamiento de PostgreSQL 16](#11-instalación-y-afinamiento-de-postgresql-16)
12. [Configuración y Arquitectura del Backend FastAPI](#12-configuración-y-arquitectura-del-backend-fastapi)
13. [Configuración y Compilación de la Aplicación Móvil Flutter](#13-configuración-y-compilación-de-la-aplicación-móvil-flutter)
14. [Procedimientos de Respaldo y Restauración de Desastres](#14-procedimientos-de-respaldo-y-restauración-de-desastres)
15. [Guía de Solución de Problemas Técnicos (Troubleshooting)](#15-guía-de-solución-de-problemas-técnicos-troubleshooting)
16. [Procedimiento de Despliegue 100% Offline (Instalación desde Cero)](#16-procedimiento-de-despliegue-100-offline-instalación-desde-cero)

---

## 1. Arquitectura General del Sistema

AgriSmart ha sido diseñado para entornos rurales y agrícolas donde la infraestructura de telecomunicaciones públicas es inexistente o inestable. Opera bajo un esquema de **red local totalmente desconectada (Air-Gapped)**.

```
┌───────────────────────────────────────────────────────────────────────────────────┐
│                              CAPA 1: SENSORES Y CAMPO                             │
│   SHT31 (Temp/Hum) │ MAX6675 (Termopar) │ Sensor Suelo │ Sonda pH │ Batería Li-Ion│
└─────────────────────────────────────────┬─────────────────────────────────────────┘
                                          │ Lectura Analógica / Digital / SPI / I2C
                                          ▼
┌───────────────────────────────────────────────────────────────────────────────────┐
│                            CAPA 2: TRANSMISIÓN RF ESP32                           │
│   ESP32 SoC + Transceptor SX1276 / SX1262 LoRaWAN                                 │
│   - Empaquetado binario compacto de 12 bytes (>hHhHHH)                            │
│   - Frecuencia: AU915 Sub-banda 2 (Canales 8 a 15, 916.8 a 918.2 MHz)             │
│   - Modo de energía: Deep-Sleep (< 25 µA) con ciclo de reporte de 15 minutos      │
└─────────────────────────────────────────┬─────────────────────────────────────────┘
                                          │ Radiofrecuencia LoRaWAN (Alcance 3-10 km)
                                          ▼
┌───────────────────────────────────────────────────────────────────────────────────┐
│                         CAPA 3: CONCENTRADOR RAK7240CV2                           │
│   Gateway LoRaWAN Exterior (IP67) con Concentrador SX1302                         │
│   - Built-in Network Server (BNS) local (Sin dependencia de la nube)              │
│   - Codec JavaScript dual integrado (WisGateOS 1.x / 2.x)                         │
│   - Conexión Ethernet LAN / Wi-Fi local al servidor Ubuntu                        │
└─────────────────────────────────────────┬─────────────────────────────────────────┘
                                          │ HTTP POST (Webhook JSON + X-Gateway-Token)
                                          ▼
┌───────────────────────────────────────────────────────────────────────────────────┐
│                     CAPA 4: SERVIDOR DE APLICACIÓN Y DATOS                        │
│   Ubuntu Server (Docker Compose) en Red LAN                                       │
│   ├── Backend FastAPI (Python 3.11):                                              │
│   │   - Ingesta, validación Pydantic, deduplicación por f_cnt, API REST           │
│   │   - Documentación Swagger UI servida 100% offline (sin CDN)                   │
│   └── PostgreSQL 16 Alpine (Base: campamento_agro_db, Schema: agrismart):         │
│       - Índices compuestos para series temporales y deduplicación O(1)            │
│       - Persistencia física protegida y respaldo binario automatizado             │
└─────────────────────────────────────────▲─────────────────────────────────────────┘
                                          │
                                          │ HTTP REST LAN (Cleartext Permitido)
                                          │ Wi-Fi Local (Sin Internet)
                                          ▼
┌───────────────────────────────────────────────────────────────────────────────────┐
│                         CAPA 5: CLIENTE MÓVIL FLUTTER                             │
│   Aplicación Android Nativa (APK Release: 51 MB)                                 │
│   - Ajuste de IP/Puerto del servidor en caliente sin recompilar                   │
│   - Monitoreo en tiempo real, histórico con filtros y curvas FL Chart             │
└───────────────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Diagrama de Componentes

```mermaid
flowchart TD
    subgraph Dispositivos_Campo ["Capa de Sensores (Hardware)"]
        S1["Sensor Temp/Humedad SHT31"] --> ESP["ESP32 + Radio SX1262"]
        S2["Termopar Suelo MAX6675"] --> ESP
        S3["Sensor Humedad Suelo"] --> ESP
        S4["Sonda pH Agua"] --> ESP
        S5["Divisor ADC Batería"] --> ESP
    end

    subgraph Red_LoRaWAN ["Concentrador LoRaWAN"]
        ESP -->|LoRa RF AU915 SB2| RAK["Gateway RAK7240CV2"]
        RAK --> DecoderJS["Decoder JavaScript (agrismart_decoder.js)"]
        DecoderJS --> WebhookHTTP["HTTP Webhook Client"]
    end

    subgraph Servidor_Ubuntu ["Servidor Ubuntu 100% Offline (Docker Compose)"]
        WebhookHTTP -->|POST /api/v1/ingesta| FastAPI["FastAPI Backend (Uvicorn / Python 3.11)"]
        
        subgraph FastAPI_Modules ["Módulos FastAPI"]
            AuthMod["Middleware Auth (X-Gateway-Token)"]
            IngestMod["IngestService (Deduplicación & Auto-Provision)"]
            NodeMod["NodeService (Gestión Parcelas)"]
            ReadMod["ReadingService (Series Temporales)"]
            StatMod["StatsService (Agregaciones SQL)"]
        end

        FastAPI --> AuthMod --> IngestMod
        FastAPI --> NodeMod
        FastAPI --> ReadMod
        FastAPI --> StatMod

        IngestMod --> Pool["Asyncpg Pool (pool_pre_ping=True)"]
        NodeMod --> Pool
        ReadMod --> Pool
        StatMod --> Pool

        Pool --> PG[("PostgreSQL 16 (campamento_agro_db)")]
        
        CronBackup["Cron Local (02:00 AM)"] -->|backup_db.sh| BackupStore[("/backups (*.dump + *.sha256)")]
    end

    subgraph Aplicacion_Movil ["Cliente Móvil de Campo"]
        AppFlutter["App Flutter Android"] -->|GET /api/v1/nodos| FastAPI
        AppFlutter -->|GET /api/v1/lecturas| FastAPI
        AppFlutter -->|GET /api/v1/estadisticas| FastAPI
        AppFlutter -->|GET /health| FastAPI
    end

    classDef hardware fill:#fff3e0,stroke:#e65100,stroke-width:2px;
    classDef lora fill:#e1f5fe,stroke:#0288d1,stroke-width:2px;
    classDef server fill:#e8f5e9,stroke:#2e7d32,stroke-width:2px;
    classDef mobile fill:#f3e5f5,stroke:#7b1fa2,stroke-width:2px;

    class S1,S2,S3,S4,S5,ESP hardware;
    class RAK,DecoderJS,WebhookHTTP lora;
    class FastAPI,PG,FastAPI_Modules,Pool,CronBackup,BackupStore server;
    class AppFlutter mobile;
```

---

## 3. Tecnologías Utilizadas y Justificación

| Tecnología | Versión | Rol en la Solución | Justificación Técnica |
| :--- | :---: | :--- | :--- |
| **Ubuntu Server** | 24.04 / 26.04 | Sistema Operativo Host | Estabilidad de kernel Linux, soporte nativo de Systemd y compatibilidad total con Docker en modo air-gapped. |
| **Docker Engine** | 24.0+ / 29.1+ | Contenedorización | Aislamiento completo de procesos, portabilidad sin dependencias del host e inicio desatendido mediante bundles tar.gz. |
| **Docker Compose** | v2.20+ / v5.7+ | Orquestación Local | Gestión declarativa de red privada (172.28.0.0/16), volúmenes persistentes y políticas `restart: unless-stopped`. |
| **PostgreSQL** | 16-alpine | Motor de Base de Datos | Transaccionalidad ACID, índices B-Tree avanzados para series temporales, bajo consumo de memoria (~60 MB) y estabilidad en fallos. |
| **Python** | 3.11-slim | Entorno Backend | Eficiencia de ejecución, tipado estricto con Pydantic v2 y soporte nativo asíncrono para concurrencia de telemetría. |
| **FastAPI** | 0.111.0 | Framework REST API | Arquitectura asíncrona no bloqueante (ASGI con Uvicorn), validación automática y generación de OpenAPI offline. |
| **SQLAlchemy** | 2.0.31 | Mapeador Objeto-Relacional | Uso de sintaxis moderna `select()` 2.0, sesiones asíncronas con `asyncpg` y resiliencia de reconexión con `pool_pre_ping`. |
| **Asyncpg** | 0.29.0 | Driver de Base de Datos | Driver binario nativo para PostgreSQL de alto rendimiento con timeouts de socket de 5 segundos. |
| **Flutter / Dart** | 3.44 / 3.12 | Frontend Móvil Android | Framework multiplataforma de alto rendimiento a 60 fps, compilación directa a binario ARM nativo sin navegadores web embebidos. |
| **RAK7240CV2** | WisGateOS 2.x | Gateway LoRaWAN | Hardware industrial IP67 con concentrador SX1302 de 16 canales y Network Server embebido para operación autónoma. |
| **ESP32** | Xtensa Dual-Core | Nodo Sensor de Campo | Controlador de bajo costo, soporte de Deep-Sleep (< 25 µA) e interfaces nativas SPI/I2C/ADC para sensores agrícolas. |

---

## 4. Estructura del Proyecto y Directorios

```
/home/robinson/Documentos/AgriSmart/
├── .env                                # Variables de entorno activas del sistema
├── .env.example                        # Plantilla documentada de variables de configuración
├── docker-compose.yml                  # Configuración de servicios Docker (backend + postgres)
│
├── backend/                            # MÓDULO BACKEND FASTAPI
│   ├── Dockerfile                      # Imagen Docker optimizada con wheelhouse offline
│   ├── requirements.txt                # Dependencias fijadas (pinned)
│   ├── alembic.ini                     # Configuración del gestor de migraciones Alembic
│   ├── wheelhouse/                     # 50 archivos .whl para instalación 100% offline
│   ├── alembic/                        # Historial y versiones de migraciones
│   │   └── versions/001_initial_schema.py
│   ├── app/                            # CÓDIGO FUENTE BACKEND (Clean Architecture)
│   │   ├── main.py                     # Entrypoint, CORS, manejo de excepciones y docs
│   │   ├── static/docs/                # Activos estáticos Swagger UI (JS, CSS, PNG)
│   │   ├── core/                       # config.py, database.py, logging.py, security.py
│   │   ├── models/                     # Modelos ORM (node.py, reading.py)
│   │   ├── schemas/                    # Esquemas Pydantic (node, reading, ingest, stats)
│   │   ├── repositories/               # Acceso a datos (node_repository, reading_repository)
│   │   ├── services/                   # Lógica de negocio (node_service, ingest_service)
│   │   └── api/v1/endpoints/           # Controladores (ingest, nodes, readings, stats)
│   └── tests/                          # Batería de pruebas unitarias (Pytest)
│
├── database/                           # MÓDULO BASE DE DATOS
│   ├── config/postgresql.conf          # Configuración afinada de memoria (WAL, buffers)
│   └── init/01_init_schema.sql         # Script SQL ejecutado en primer arranque
│
├── docker_images_bundle/               # PAQUETES DE DESPLIEGUE OFFLINE
│   ├── agrismart-docker-images.tar.gz  # Bundle comprimido (Postgres + Backend: 232 MB)
│   └── agrismart-docker-images.tar.gz.sha256 # Checksum SHA-256 de verificación
│
├── gateway/                            # MÓDULO DE INTEGRACIÓN LORAWAN
│   ├── payload_decoders/agrismart_decoder.js # Decodificador JS para WisGateOS 1.x / 2.x
│   ├── config/guia_configuracion_rak7240.md  # Manual de configuración de hardware
│   └── tests/test_integration_e2e.py   # Validador de flujo end-to-end
│
├── mobile/                             # MÓDULO APLICACIÓN MÓVIL FLUTTER
│   ├── pubspec.yaml                    # Dependencias Flutter (Dio, Provider, FL Chart)
│   ├── android/                        # Scaffolding Android nativo y NetworkSecurityConfig
│   └── lib/                            # Código modular Flutter
│       ├── main.dart                   # Inicialización y proveedores de estado
│       ├── config/                     # ApiConfig y constantes
│       ├── models/                     # Modelos de datos Dart
│       ├── providers/                  # Manejadores de estado reactivo (ChangeNotifier)
│       ├── repositories/               # Consumo de servicios REST con Dio
│       ├── screens/                    # Vistas (home, nodes, monitoring, history, stats, settings)
│       ├── utils/                      # Tema Material 3 y formateadores de fecha
│       └── widgets/                    # Componentes reutilizables (MetricCard, ConnectionBadge)
│
├── release/                            # ENTREGABLES FINALES PARA DISTRIBUCIÓN
│   └── apk/
│       ├── agrismart-release-v1.0.0.apk        # APK Android compilado (51 MB)
│       └── agrismart-release-v1.0.0.apk.sha256 # Checksum SHA-256 del instalador
│
├── backups/                            # DIRECTORIO LOCAL DE COPIAS DE SEGURIDAD
│   └── *.dump + *.sha256               # Respaldos binarios con firma criptográfica
│
├── docs/                               # DOCUMENTACIÓN TÉCNICA Y MANUALES
│   ├── manual_tecnico_agrismart.md     # Este manual técnico
│   ├── manual_usuario_agrismart.md     # Manual de usuario para operadores de campo
│   └── manual_instalacion_offline.md   # Procedimiento de instalación por USB
│
└── scripts/                            # SCRIPTS DE AUTOMATIZACIÓN Y DEVOPS
    ├── start.sh / stop.sh / restart.sh # Control de arranque y parada
    ├── status.sh                       # Diagnóstico integral de salud y memoria
    ├── backup_db.sh / restore_db.sh    # Scripts de respaldo y recuperación
    ├── install_offline.sh              # Instalador maestro desatendido
    ├── agrismart.service               # Unidad systemd para arranque automático en boot
    └── resilience/evaluate_resilience.py # Arnés automatizado de pruebas de resiliencia
```

---

## 5. Modelo de Base de Datos y Esquema Físico

La base de datos se denomina **`campamento_agro_db`**. Todos los objetos de la aplicación se alojan en el esquema dedicado **`agrismart`**.

```mermaid
erDiagram
    nodos ||--o{ lecturas_sensores : "contiene lecturas de"
    
    nodos {
        int id_nodo PK "SERIAL"
        varchar dev_eui UK "VARCHAR(16) NOT NULL"
        varchar nombre "VARCHAR(100) NOT NULL"
        varchar parcela "VARCHAR(100) NOT NULL"
        boolean activo "BOOLEAN DEFAULT true"
        timestamp creado_en "TIMESTAMP WITH TIME ZONE"
    }
    
    lecturas_sensores {
        bigint id_lectura PK "BIGSERIAL"
        int id_nodo FK "INTEGER NOT NULL REFERENCES nodos(id_nodo)"
        numeric temp_ambiente "NUMERIC(5,2)"
        numeric humedad_ambiente "NUMERIC(5,2)"
        numeric temp_termopar "NUMERIC(6,2)"
        numeric humedad_suelo "NUMERIC(5,2)"
        numeric ph_agua "NUMERIC(4,2)"
        numeric rssi "NUMERIC(5,2)"
        numeric snr "NUMERIC(5,2)"
        numeric bateria_voltaje "NUMERIC(4,3)"
        int f_cnt "INTEGER"
        timestamp medido_en "TIMESTAMP WITH TIME ZONE"
        timestamp registrado_en "TIMESTAMP WITH TIME ZONE"
    }

    infrastructure_health_audit {
        int id PK "SERIAL"
        timestamp check_time "TIMESTAMP WITH TIME ZONE"
        varchar status "VARCHAR(50)"
        text details "TEXT"
    }
```

### Índices de Base de Datos Implementados

1. **`idx_lecturas_nodo_registrado`** on `agrismart.lecturas_sensores (id_nodo, registrado_en DESC)`:  
   Optimiza las consultas de paginación e histórico de la app Flutter evitando escaneos secuenciales completos (`Seq Scan`).
2. **`idx_lecturas_nodo_medido`** on `agrismart.lecturas_sensores (id_nodo, medido_en DESC)`:  
   Garantiza ordenamiento cronológico instantáneo según la marca temporal de sensado en campo.
3. **`idx_lecturas_dedup_fcnt`** on `agrismart.lecturas_sensores (id_nodo, f_cnt)`:  
   Permite al repositorio verificar en $O(1)$ si una trama LoRaWAN ya fue procesada, descartando retransmisiones de forma inmediata.

---

## 6. Diccionario de Datos Exhaustivo

### Tabla: `agrismart.nodos`
Registra los dispositivos de campo ESP32 identificados por su dirección física LoRaWAN.

| Columna | Tipo de Dato | Nulo | Por Defecto | Restricción | Descripción |
| :--- | :--- | :---: | :---: | :---: | :--- |
| `id_nodo` | `SERIAL` | No | `nextval()` | **PRIMARY KEY** | Identificador interno autoincremental del nodo. |
| `dev_eui` | `VARCHAR(16)` | No | - | **UNIQUE** | Identificador EUI-64 único del nodo en 16 caracteres hexadecimales (ej: `A84041000181A001`). |
| `nombre` | `VARCHAR(100)` | No | - | - | Nombre descriptivo o etiqueta asignada (ej: `Sector Norte - Palto 01`). |
| `parcela` | `VARCHAR(100)` | No | - | - | Código o nombre del lote agrícola de cultivo. |
| `activo` | `BOOLEAN` | No | `true` | - | Bandera operativa; `false` deshabilita la ingesta para ese nodo. |
| `creado_en`| `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | - | Marca temporal UTC en que el nodo fue creado o auto-aprovisionado. |

### Tabla: `agrismart.lecturas_sensores`
Almacena las series temporales de mediciones agroambientales y métricas de radiofrecuencia.

| Columna | Tipo de Dato | Nulo | Rango / Unidad | Restricción | Descripción |
| :--- | :--- | :---: | :---: | :---: | :--- |
| `id_lectura` | `BIGSERIAL` | No | - | **PRIMARY KEY** | Identificador único autoincremental de la medición. |
| `id_nodo` | `INTEGER` | No | - | **FOREIGN KEY** | Referencia al nodo emisor en `agrismart.nodos(id_nodo)`. |
| `temp_ambiente`| `NUMERIC(5,2)` | Sí | -40.00 a 85.00 °C | - | Temperatura del aire medida por SHT31/DHT22. |
| `humedad_ambiente`| `NUMERIC(5,2)`| Sí | 0.00 a 100.00 % | - | Humedad relativa del aire. |
| `temp_termopar`| `NUMERIC(6,2)` | Sí | -200.0 a 1350.0 °C | - | Temperatura de suelo / sustrato leída por termopar tipo K. |
| `humedad_suelo`| `NUMERIC(5,2)` | Sí | 0.00 a 100.00 % | - | Porcentaje volumétrico de agua en suelo. |
| `ph_agua` | `NUMERIC(4,2)` | Sí | 0.00 a 14.00 pH | - | Nivel de acidez/alcalinidad del agua de riego. |
| `rssi` | `NUMERIC(5,2)` | Sí | -130.0 a 0.0 dBm | - | Potencia de señal recibida por el concentrador SX1302. |
| `snr` | `NUMERIC(5,2)` | Sí | -20.0 a 15.0 dB | - | Relación señal/ruido de la modulación LoRa. |
| `bateria_voltaje`| `NUMERIC(4,3)`| Sí | 0.000 a 5.000 V | - | Voltaje de la celda de alimentación del nodo. |
| `f_cnt` | `INTEGER` | Sí | 0 a 4,294,967,295 | - | Frame Counter secuencial emitido por la pila LoRaWAN. |
| `medido_en` | `TIMESTAMPTZ` | No | UTC | - | Fecha y hora exacta en que el nodo tomó la muestra. |
| `registrado_en`| `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | - | Fecha y hora en que el servidor recibió y almacenó la trama. |

---

## 7. Especificación Detallada de la API REST

Prefijo de Rutas: `/api/v1`  
Protocolo: `HTTP/1.1` en red local (puerto 8000).

### 7.1 Ingesta de Telemetría (Gateway Webhook)
- **Ruta**: `POST /api/v1/ingesta`
- **Cabeceras Requeridas**:
  - `Content-Type: application/json`
  - `X-Gateway-Token: AgriSmart_Gateway_Secret_2026`
- **Cuerpo de Solicitud (Formato Directo JSON)**:
  ```json
  {
    "dev_eui": "A84041000181A001",
    "temp_ambiente": 23.45,
    "humedad_ambiente": 65.20,
    "temp_termopar": 21.80,
    "humedad_suelo": 48.50,
    "ph_agua": 6.85,
    "f_cnt": 1042,
    "bateria_voltaje": 3.750,
    "rssi": -85.0,
    "snr": 8.5,
    "medido_en": "2026-11-17T22:30:00Z"
  }
  ```
- **Cuerpo de Solicitud (Formato Nativo WisGateOS 2.0 / ChirpStack)**:
  ```json
  {
    "devEUI": "A84041000181A001",
    "fCnt": 1042,
    "object": {
      "temp_ambiente": 23.45,
      "humedad_ambiente": 65.20,
      "temp_termopar": 21.80,
      "humedad_suelo": 48.50,
      "ph_agua": 6.85,
      "bateria_voltaje": 3.750
    },
    "rxInfo": [
      { "rssi": -85, "snr": 8.5 }
    ]
  }
  ```
- **Respuestas**:
  - `201 Created`:
    ```json
    {
      "status": "success",
      "message": "Telemetría procesada y almacenada exitosamente en PostgreSQL.",
      "id_lectura": 154,
      "dev_eui": "A84041000181A001",
      "id_nodo": 1,
      "duplicado": false,
      "registrado_en": "2026-11-17T22:30:01.124Z",
      "medido_en": "2026-11-17T22:30:00Z"
    }
    ```
  - `200 OK` (Trama duplicada descartada limpiamente):
    ```json
    {
      "status": "duplicate_ignored",
      "message": "Trama LoRaWAN ya registrada previamente (descartada por deduplicación).",
      "id_lectura": null,
      "dev_eui": "A84041000181A001",
      "id_nodo": 1,
      "duplicado": true,
      "registrado_en": "2026-11-17T22:30:05.210Z",
      "medido_en": "2026-11-17T22:30:00Z"
    }
    ```
  - `401 Unauthorized`: Token de seguridad ausente o no coincidente.
  - `422 Unprocessable Entity`: DevEUI inválido (no cumple 16 caracteres hexadecimales).

### 7.2 Listar Nodos
- **Ruta**: `GET /api/v1/nodos?activo=true&parcela=Sector-A&limit=50&offset=0`
- **Respuesta `200 OK`**:
  ```json
  {
    "total": 1,
    "limit": 50,
    "offset": 0,
    "nodos": [
      {
        "id_nodo": 1,
        "dev_eui": "A84041000181A001",
        "nombre": "Sector Norte - Palto 01",
        "parcela": "Sector-A",
        "activo": true,
        "creado_en": "2026-11-17T15:00:00Z"
      }
    ]
  }
  ```

### 7.3 Última Medición de un Nodo
- **Ruta**: `GET /api/v1/lecturas/{id_nodo}/ultima`
- **Respuesta `200 OK`**:
  ```json
  {
    "id_lectura": 154,
    "id_nodo": 1,
    "temp_ambiente": 23.45,
    "humedad_ambiente": 65.20,
    "temp_termopar": 21.80,
    "humedad_suelo": 48.50,
    "ph_agua": 6.85,
    "rssi": -85.0,
    "snr": 8.5,
    "bateria_voltaje": 3.750,
    "f_cnt": 1042,
    "medido_en": "2026-11-17T22:30:00Z",
    "registrado_en": "2026-11-17T22:30:01.124Z"
  }
  ```

### 7.4 Estadísticas Agregadas
- **Ruta**: `GET /api/v1/estadisticas/{id_nodo}?fecha_desde=2026-11-01T00:00:00Z`
- **Respuesta `200 OK`**:
  ```json
  {
    "id_nodo": 1,
    "fecha_desde": "2026-11-01T00:00:00Z",
    "fecha_hasta": null,
    "total_lecturas": 1000,
    "estadisticas": {
      "temp_ambiente": { "min": 14.50, "max": 28.30, "avg": 21.15, "conteo": 1000 },
      "humedad_ambiente": { "min": 42.10, "max": 95.00, "avg": 68.40, "conteo": 1000 },
      "temp_termopar": { "min": 16.00, "max": 22.40, "avg": 19.80, "conteo": 1000 },
      "humedad_suelo": { "min": 35.00, "max": 58.20, "avg": 46.10, "conteo": 1000 },
      "ph_agua": { "min": 6.20, "max": 7.10, "avg": 6.65, "conteo": 1000 },
      "rssi": { "min": -102.0, "max": -72.0, "avg": -84.2, "conteo": 1000 },
      "snr": { "min": -2.0, "max": 12.0, "avg": 7.8, "conteo": 1000 }
    }
  }
  ```

### 7.5 Diagnóstico de Salud
- **Ruta**: `GET /health`
- **Respuesta `200 OK`**:
  ```json
  {
    "status": "healthy",
    "database": {
      "status": "connected",
      "name": "campamento_agro_db"
    },
    "uptime_seconds": 1562.16,
    "timestamp_utc": "2026-11-17T23:23:53Z"
  }
  ```

---

## 8. Configuración del Gateway LoRaWAN RAK7240CV2

El concentrador RAK WisGate Edge Prime RAK7240CV2 se configura a través de su interfaz web local (`http://192.168.1.50` por defecto en puerto Ethernet):

### 8.1 Modo Operativo: Built-in Network Server (BNS)
1. Iniciar sesión en el portal Web de WisGateOS.
2. Navegar a **LoRa® Network** $\rightarrow$ **Network Settings**.
3. Seleccionar **Mode: Built-in Network Server**. (Desactiva reenvíos Packet Forwarder a la nube como The Things Network o Helium).

### 8.2 Plan de Frecuencias: AU915 Sub-Banda 2 (Ecuador ARCOTEL)
1. En **Channel Plan**, seleccionar **Region: AU915**.
2. Habilitar **Sub-band 2** (Canales 8 al 15):
   - Canal 8: `916.8 MHz`
   - Canal 9: `917.0 MHz`
   - Canal 10: `917.2 MHz`
   - Canal 11: `917.4 MHz`
   - Canal 12: `917.6 MHz`
   - Canal 13: `917.8 MHz`
   - Canal 14: `918.0 MHz`
   - Canal 15: `918.2 MHz`
   - Canal de Enlace Descendente (Downlink): `923.3 MHz` a `927.5 MHz`.
3. Deshabilitar las demás sub-bandas para evitar interferencias y optimizar la sincronización de los nodos ESP32.

### 8.3 Configuración de Aplicación y HTTP Integration
1. Navegar a **Applications** $\rightarrow$ **Add Application**:
   - **Application Name**: `AgriSmart-IoT`
   - **Application Description**: `Monitoreo Agroambiental Local`
2. En la pestaña **Integration**:
   - Seleccionar **HTTP Integration**.
   - **HTTP Endpoint URL**: `http://192.168.1.100:8000/api/v1/ingesta` (Sustituir por la IP fija del servidor Ubuntu).
   - **Event Endpoint**: Dejar igual o apuntar a la misma ruta.
   - **Custom Headers**:
     - Nombre: `X-Gateway-Token`
     - Valor: `AgriSmart_Gateway_Secret_2026`

---

## 9. Especificación del Payload y Decoder JavaScript

El payload binario emitido por el firmware del ESP32 consta de **12 bytes**:

```text
Byte:    [0   1]   [2   3]   [4   5]   [6   7]   [8   9]   [10  11]
Campo:   TempAmb   HumAmb    TempTerm  HumSuelo  pHAqua    BatVolt
Tipo:    int16BE   uint16BE  int16BE   uint16BE  uint16BE  uint16BE
Escala:  / 100.0   / 100.0   / 10.0    / 100.0   / 100.0   / 1000.0
```

### Código Fuente del Decodificador (`gateway/payload_decoders/agrismart_decoder.js`)

Este script se pega en la pestaña **Payload Codec** de la aplicación en el RAK7240CV2. Proporciona compatibilidad dual para WisGateOS 2.x (`decodeUplink`) y WisGateOS 1.x (`Decode`):

```javascript
/**
 * Decoder JavaScript Dual para Gateway RAK7240CV2 (WisGateOS 1.x / 2.x)
 * Plataforma AgriSmart IoT - Red Offline
 */

function parseAgriSmartPayload(bytes) {
  if (!bytes || bytes.length < 12) {
    return { error: "Payload invalido: Se requieren exactamente 12 bytes" };
  }

  // 1. Temperatura Ambiente (int16BE / 100.0) -> Rango -40.00 a 85.00 °C
  var rawTempAmb = (bytes[0] << 8) | bytes[1];
  if (rawTempAmb & 0x8000) rawTempAmb = rawTempAmb - 0x10000;
  var temp_ambiente = (rawTempAmb === 0x7FFF) ? null : parseFloat((rawTempAmb / 100.0).toFixed(2));

  // 2. Humedad Ambiente (uint16BE / 100.0) -> Rango 0.00 a 100.00 %
  var rawHumAmb = (bytes[2] << 8) | bytes[3];
  var humedad_ambiente = (rawHumAmb === 0xFFFF) ? null : parseFloat((rawHumAmb / 100.0).toFixed(2));

  // 3. Temperatura Termopar Suelo (int16BE / 10.0) -> Rango -200.0 a 1350.0 °C
  var rawTempTerm = (bytes[4] << 8) | bytes[5];
  if (rawTempTerm & 0x8000) rawTempTerm = rawTempTerm - 0x10000;
  var temp_termopar = (rawTempTerm === 0x7FFF) ? null : parseFloat((rawTempTerm / 10.0).toFixed(1));

  // 4. Humedad del Suelo (uint16BE / 100.0) -> Rango 0.00 a 100.00 %
  var rawHumSuelo = (bytes[6] << 8) | bytes[7];
  var humedad_suelo = (rawHumSuelo === 0xFFFF) ? null : parseFloat((rawHumSuelo / 100.0).toFixed(2));

  // 5. pH del Agua de Riego (uint16BE / 100.0) -> Rango 0.00 a 14.00 pH
  var rawPh = (bytes[8] << 8) | bytes[9];
  var ph_agua = (rawPh === 0xFFFF) ? null : parseFloat((rawPh / 100.0).toFixed(2));

  // 6. Voltaje de Batería (uint16BE / 1000.0) -> Rango 0.000 a 5.000 V
  var rawBat = (bytes[10] << 8) | bytes[11];
  var bateria_voltaje = (rawBat === 0x0000) ? null : parseFloat((rawBat / 1000.0).toFixed(3));

  return {
    temp_ambiente: temp_ambiente,
    humedad_ambiente: humedad_ambiente,
    temp_termopar: temp_termopar,
    humedad_suelo: humedad_suelo,
    ph_agua: ph_agua,
    bateria_voltaje: bateria_voltaje
  };
}

// Interfaz ChirpStack v4 / WisGateOS 2.0
function decodeUplink(input) {
  var bytes = input.bytes;
  var decoded = parseAgriSmartPayload(bytes);
  if (decoded.error) {
    return { errors: [decoded.error] };
  }
  return { data: decoded };
}

// Interfaz Legacy WisGateOS 1.x
function Decode(fPort, bytes, variables) {
  return parseAgriSmartPayload(bytes);
}
```

---

## 10. Instalación y Configuración de Docker y Docker Compose

### 10.1 Red Interna Aislada
En [docker-compose.yml](file:///home/robinson/Documentos/AgriSmart/docker-compose.yml), los servicios se intercomunican mediante la red bridge nombrada `agrismart_lan_network`:
```yaml
networks:
  agrismart-network:
    name: agrismart_lan_network
    driver: bridge
    ipam:
      driver: default
      config:
        - subnet: 172.28.0.0/16
```
- Aísla el tráfico interno de la base de datos impidiendo que dispositivos externos en la LAN alcancen PostgreSQL directamente a menos que se exponga el puerto 5432.

### 10.2 Políticas de Reinicio Automático
Ambos contenedores (`agrismart-backend` y `agrismart-postgres`) declaran:
```yaml
restart: unless-stopped
```
Si el host experimenta un corte eléctrico y reinicia, el daemon de Docker restaurará los servicios inmediatamente sin intervención manual.

### 10.3 Comprobaciones de Salud (Healthchecks)
- **PostgreSQL**: Verifica que el socket local responda consultas:
  ```yaml
  healthcheck:
    test: ["CMD-SHELL", "pg_isready -U $$POSTGRES_USER -d $$POSTGRES_DB"]
    interval: 5s
    timeout: 5s
    retries: 5
    start_period: 10s
  ```
- **FastAPI**: El backend espera que PostgreSQL esté en estado `service_healthy` antes de arrancar (`depends_on`), y ejecuta su propio chequeo local:
  ```yaml
  healthcheck:
    test: ["CMD", "curl", "-f", "http://localhost:8000/health"]
    interval: 15s
    timeout: 5s
    retries: 3
    start_period: 10s
  ```

---

## 11. Instalación y Afinamiento de PostgreSQL 16

La base de datos se ejecuta sobre la imagen oficial `postgres:16-alpine`.

### 11.1 Configuración de Memoria y Rendimiento (`database/config/postgresql.conf`)
Para optimizar el rendimiento de inserción de series temporales en un servidor de 4 a 8 GB de RAM:
```ini
# Conectividad
listen_addresses = '*'
max_connections = 100

# Memoria y Buffers
shared_buffers = 512MB
work_mem = 16MB
maintenance_work_mem = 64MB
effective_cache_size = 1536MB

# Write-Ahead Logging (WAL) para Integridad y Resiliencia
wal_level = replica
synchronous_commit = on
checkpoint_timeout = 10min
checkpoint_completion_target = 0.9
max_wal_size = 1GB
min_wal_size = 80MB

# Ajustes de Planificador para SSD
random_page_cost = 1.1
effective_io_concurrency = 200
```

### 11.2 Persistencia Física
Los datos no residen dentro de la capa efímera del contenedor; se montan en el volumen nombrado `postgres_data` mapeado físicamente en `/var/lib/docker/volumes/agrismart_postgres_data/_data`. La destrucción accidental de contenedores (`docker compose down`) no borra la información.

---

## 12. Configuración y Arquitectura del Backend FastAPI

El backend adopta los principios de **Clean Architecture**:

1. **`core/database.py`**: Configura `create_async_engine` con:
   - `pool_pre_ping=True`: Descarta automáticamente conexiones rotas cuando la base de datos se reinicia.
   - `connect_args={"timeout": 5.0, "command_timeout": 10.0}`: Previene congelamientos indefinidos de sockets ante cortes abruptos de red.
   - `pool_size=10`, `max_overflow=20`: Permite absorber picos de concurrencia de más de 200 req/s.
2. **`services/ingest_service.py`**:
   - **Auto-Aprovisionamiento Seguro**: Registra nuevos DevEUIs automáticamente si `AUTO_PROVISION_NODES=True`. Maneja condiciones de carrera (`UniqueViolationError`) ejecutando `session.rollback()` y recuperando el nodo en caso de colisión de microsegundos.
   - **Separación Temporal**: Extrae `medido_en` del paquete o genera `registrado_en = datetime.now(timezone.utc)`.
3. **Swagger UI 100% Offline**:
   - Se configuró `docs_url=None` en la instancia `FastAPI()`.
   - Se montó `/static` hacia `/app/app/static`.
   - La función `custom_swagger_ui_html()` carga localmente `/static/docs/swagger-ui-bundle.js` y `swagger-ui.css`, permitiendo a los técnicos inspeccionar la API sin Internet.

---

## 13. Configuración y Compilación de la Aplicación Móvil Flutter

### 13.1 Permisos Android y Red Sin Cifrado LAN
Android 9+ (Pie) bloquea por defecto el tráfico HTTP en texto claro. En [network_security_config.xml](file:///home/robinson/Documentos/AgriSmart/mobile/android/app/src/main/res/xml/network_security_config.xml) se habilitó explícitamente:
```xml
<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
    <base-config cleartextTrafficPermitted="true">
        <trust-anchors>
            <certificates src="system" />
        </trust-anchors>
    </base-config>
</network-security-config>
```

### 13.2 Procedimiento de Compilación Release
La compilación se ejecuta con el SDK oficial de Flutter:
```bash
cd /home/robinson/Documentos/AgriSmart/mobile
flutter pub get
flutter build apk --release
```
El instalador generado se ubica en:
`build/app/outputs/flutter-apk/app-release.apk`  
Y se copia a la carpeta de distribución:
`release/apk/agrismart-release-v1.0.0.apk` (51 MB).

---

## 14. Procedimientos de Respaldo y Restauración de Desastres

### 14.1 Respaldo Físico (`scripts/backup_db.sh`)
Genera un volcado binario comprimido con verificación criptográfica:
```bash
./scripts/backup_db.sh
```
1. Invoca `pg_dump -U agrismart_admin -d campamento_agro_db -F c -b -v`.
2. Genera la suma criptográfica: `sha256sum campamento_agro_db_*.dump > ...sha256`.
3. Aplica política de retención automática purgando respaldos de más de 30 días.

### 14.2 Restauración de Emergencia (`scripts/restore_db.sh`)
Restaura la base de datos completa garantizando integridad:
```bash
./scripts/restore_db.sh campamento_agro_db_20261117_175801.dump
```
O de forma desatendida para scripts automatizados:
```bash
FORCE=1 ./scripts/restore_db.sh campamento_agro_db_20261117_175801.dump
```
1. Comprueba el checksum `sha256sum -c`. Si el archivo está corrupto, aborta antes de tocar la base de datos.
2. Desconecta las sesiones activas en PostgreSQL (`pg_terminate_backend`).
3. Ejecuta `pg_restore --clean --if-exists`, reconstruyendo tablas, secuencias e índices.

---

## 15. Guía de Solución de Problemas Técnicos (Troubleshooting)

### 1. El backend no inicia o marca `unhealthy`
- **Diagnóstico**: Ejecutar `docker logs --tail 50 agrismart-backend`.
- **Causa común**: PostgreSQL aún no ha completado el proceso de arranque o la contraseña en `.env` no coincide.
- **Solución**: Verificar `.env` y ejecutar `./scripts/restart.sh`.

### 2. El Webhook del gateway retorna HTTP 401 Unauthorized
- **Causa**: El token enviado por el RAK7240CV2 en la cabecera `X-Gateway-Token` no coincide con `GATEWAY_WEBHOOK_TOKEN` en `.env`.
- **Solución**: Verificar en WisGateOS que el valor del header coincida con `AgriSmart_Gateway_Secret_2026`.

### 3. El Webhook retorna HTTP 422 Unprocessable Entity
- **Causa**: El DevEUI emitido contiene caracteres no hexadecimales o no tiene 16 caracteres.
- **Solución**: Inspeccionar el log del backend (`docker logs agrismart-backend`). Confirmar que el nodo transmita un DevEUI válido (ej: `A84041000181A001`).

### 4. La app móvil muestra "Error de conexión" al probar la IP
- **Causa 1**: El teléfono no está en la misma subred Wi-Fi que el servidor Ubuntu.
- **Causa 2**: El firewall de Ubuntu (`ufw`) está bloqueando el puerto 8000.
  - *Solución*: En el servidor, ejecutar: `sudo ufw allow 8000/tcp`.

---

## 16. Procedimiento de Despliegue 100% Offline (Instalación desde Cero)

Para instalar la plataforma en un servidor nuevo sin Internet:

```
[ PASO 1: Transferir la Carpeta por USB ]
  - En la máquina de preparación, copiar la carpeta AgriSmart/ a una memoria USB.
  - Conectar la USB al servidor Ubuntu offline.
  - Copiar la carpeta al directorio de trabajo:
      sudo mkdir -p /media/usb
      sudo mount /dev/sdb1 /media/usb
      cp -r /media/usb/AgriSmart /home/robinson/Documentos/
      cd /home/robinson/Documentos/AgriSmart

[ PASO 2: Ejecutar el Instalador Maestro ]
      chmod +x scripts/*.sh scripts/offline/*.sh
      ./scripts/install_offline.sh

  El instalador validará automáticamente el kernel, cargará las imágenes Docker
  desde docker_images_bundle/ y levantará los servicios en segundo plano.

[ PASO 3: Verificar Salud de los Servicios ]
      ./scripts/status.sh

[ PASO 4: Habilitar Servicio Systemd para Inicio Automático ]
      sudo cp scripts/agrismart.service /etc/systemd/system/
      sudo systemctl daemon-reload
      sudo systemctl enable --now agrismart.service
```
