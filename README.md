# AgriSmart IoT - Sistema Agroambiental Offline

Plataforma integral de monitoreo agroambiental IoT diseñada específicamente para entornos rurales y agrícolas con conectividad limitada o nula (operación 100% offline / Air-Gapped).

---

## 🌾 Características Principales

- **Operación 100% Desconectada (Air-Gapped)**: Funciona en red local LAN/Wi-Fi sin depender de servicios en la nube o conexión a Internet.
- **Capa IoT LoRaWAN**: Comunicación de largo alcance con nodos sensores ESP32 (temperatura, humedad ambiental, temperatura de compostaje, humedad de suelo, pH y nivel de batería).
- **Gateway & Ingesta**: Decodificador JavaScript integrado para Gateways LoRaWAN (ej. RAK7240CV2) e ingesta HTTP/REST en tiempo real.
- **Backend Robusto**: FastAPI con PostgreSQL 16 y optimizaciones para series temporales y concurrencia.
- **Panel Administrativo & API REST**: Métricas del sistema, panel de control web (`/admin`), documentación interactiva (`/docs`) y gestión de operadores.
- **Aplicación Móvil Offline**: App móvil desarrollada en Flutter para técnicos y operarios en campo, con sincronización local y distribución directa de APK sin Play Store.
- **Respaldo y Resiliencia**: Scripts automatizados de backup, rotación de respaldos, y comprobación de resiliencia ante cortes eléctricos y reinicios de contenedores.

---

## 📂 Estructura del Repositorio

```text
├── backend/                  # API REST FastAPI, modelos SQLAlchemy, migraciones y servidor
│   ├── app/                  # Código fuente (endpoints, modelos, schemas, servicios)
│   ├── alembic/              # Control de versiones de esquema de base de datos
│   ├── wheelhouse/           # Paquetes Python precompilados para instalación offline
│   └── tests/                # Pruebas unitarias e integración E2E
├── database/                 # Configuración PostgreSQL e scripts de inicialización SQL
│   ├── init/                 # Scripts DDL y esquemas iniciales
│   └── config/               # postgresql.conf optimizado para IoT
├── gateway/                  # Decodificador de payloads LoRaWAN y guías de configuración
│   └── payload_decoders/     # agrismart_decoder.js para RAK7240
├── mobile/                   # Código fuente de la aplicación móvil en Flutter
│   └── lib/                  # Vistas, repositorios, proveedores y lógica de la app
├── release/                  # Artefactos y APKs de producción compilados
│   └── apk/                  # Instaladores Android para distribución directa
├── scripts/                  # Automatización de despliegue, backups y pruebas
│   ├── offline/              # Empaquetado y carga de imágenes Docker y paquetes
│   ├── resilience/           # Suites de prueba de resiliencia y recuperación
│   ├── start.sh / stop.sh    # Control de servicios
│   └── backup_db.sh          # Respaldo automático de base de datos
├── docs/                     # Manuales técnicos y de usuario completos
├── docker-compose.yml        # Orquestación de servicios (FastAPI + PostgreSQL)
└── .env.example              # Plantilla de variables de entorno
```

---

## 🚀 Despliegue Rápido (Local / Offline)

### 1. Configuración de Variables de Entorno
```bash
cp .env.example .env
# Ajustar valores si es necesario (contraseñas, puertos, IP del host)
```

### 2. Iniciar Servicios
```bash
chmod +x scripts/*.sh
./scripts/start.sh
```

O directamente con Docker Compose:
```bash
docker compose up -d
```

### 3. Verificar Estado
```bash
./scripts/status.sh
```

- **Panel de Administración**: `http://localhost:8000/admin`
- **Documentación API**: `http://localhost:8000/docs`
- **Healthcheck**: `http://localhost:8000/health`

---

## 📱 Instalación de la Aplicación Móvil

Para operarios en campo, el instalador APK está disponible en:
- `release/apk/agrismart-release-v1.2.0.apk`
- Vía web a través del panel de administración (`http://<IP_HOST>:8000/admin`).

---

## 📖 Documentación

Para especificaciones detalladas, diagramas de arquitectura y guías paso a paso:
- [Manual para No Programadores (Paso a paso fácil)](docs/MANUAL_PARA_NO_PROGRAMADORES.md)
- [Manual Técnico Completo](docs/MANUAL_TECNICO.md)
- [Manual de Usuario](docs/MANUAL_USUARIO.md)
- [Guía de Instalación Offline](docs/manual_instalacion_offline.md)
