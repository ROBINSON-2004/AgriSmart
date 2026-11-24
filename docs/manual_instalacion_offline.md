# Manual de Instalación y Operación Offline - AgriSmart IoT
**Infraestructura de Servidor Local para Redes Aisladas (LAN/Wi-Fi)**

---

## 1. Requisitos Previos del Sistema

### 1.1 Servidor Físico / Host (Ubuntu Server 22.04 / 24.04 LTS)
* **Arquitectura**: x86_64 / amd64.
* **Memoria RAM**: Mínimo 4 GB (Recomendado 8 GB o superior para almacenamiento temporal y checkpoints).
* **Almacenamiento**: Mínimo 20 GB de espacio libre en disco (SSD preferido para series temporales).
* **Puertos de Red Requeridos (LAN)**:
  * `5432/TCP`: PostgreSQL 16.
  * `8000/TCP`: API FastAPI Backend.
  * `1883/TCP`: Broker MQTT (para ingesta de telemetría de gateways).
  * `123/UDP`: Servicio NTP local (`chrony`).

### 1.2 Software Preinstalado en el Servidor
* **Docker Engine**: Versión `>= 24.0.0`
* **Docker Compose Plugin**: Versión `>= v2.20.0`
* **Utilidades del sistema**: `tar`, `gzip`, `sha256sum`, `curl`, `ss`.

---

## 2. Preparación del Paquete en la Máquina con Conexión a Internet

Antes de acudir a la instalación en campo o en el centro de datos aislado, debe ejecutarse la preparación de los artefactos en un equipo con salida a Internet.

### 2.1 Descarga de Dependencias Python (Wheelhouse)
Ejecute en la raíz del repositorio:
```bash
./scripts/offline/download_wheels.sh
```
Esto descargará todos los paquetes binarios `.whl` de FastAPI, SQLAlchemy 2.0, asyncpg, psycopg2 y Pydantic en `backend/wheelhouse/`.

### 2.2 Descarga y Empaquetado de Imágenes Docker
Ejecute el script automatizado:
```bash
./scripts/offline/save_images.sh
```
El script realizará:
1. `docker pull postgres:16-alpine`
2. Construcción local de `agrismart-backend:1.0.0`
3. Exportación y compresión mediante `docker save ... | gzip > agrismart-docker-images.tar.gz`
4. Generación del archivo de firma criptográfica `agrismart-docker-images.tar.gz.sha256`

### 2.3 Estructura para Transferencia por Memoria USB
Copie a la memoria USB formateada en ext4 o NTFS:
```text
USB_DRIVE/
└── AgriSmart/
    ├── .env.example
    ├── docker-compose.yml
    ├── backend/
    ├── database/
    ├── scripts/
    ├── docs/
    ├── release/
    │   └── apk/
    │       ├── agrismart-release-v1.0.0.apk
    │       └── agrismart-release-v1.0.0.apk.sha256
    └── docker_images_bundle/
        ├── agrismart-docker-images.tar.gz
        └── agrismart-docker-images.tar.gz.sha256
```

---

## 3. Instalación en el Servidor Ubuntu Offline

### 3.1 Montaje de la Memoria USB
Inserte la memoria USB en el servidor Ubuntu y monte el dispositivo:
```bash
# 1. Identificar el dispositivo (ej. /dev/sdb1)
lsblk

# 2. Crear punto de montaje y montar
sudo mkdir -p /media/usb
sudo mount /dev/sdb1 /media/usb

# 3. Copiar la carpeta del proyecto al directorio de trabajo
cp -r /media/usb/AgriSmart /home/robinson/Documentos/
cd /home/robinson/Documentos/AgriSmart

# 4. Desmontar la memoria USB con seguridad
sudo umount /media/usb
```

### 3.2 Ejecución del Instalador Maestro Offline
Ejecute el script de instalación automatizado:
```bash
./scripts/install_offline.sh
```
El instalador realizará secuencialmente:
1. Verificación del entorno (`scripts/offline/verify_environment.sh`).
2. Configuración del archivo de entorno `.env` a partir de `.env.example`.
3. Verificación de integridad SHA-256 y carga de imágenes con `docker load`.
4. Levantamiento de la red interna Docker `agrismart_lan_network` y volúmenes.
5. Inicialización de la base de datos `campamento_agro_db`.
6. Espera y validación de las comprobaciones de salud (*Healthchecks*).

---

## 4. Gestión y Operaciones del Servicio

### 4.1 Comandos de Control Diario
| Operación | Comando |
| :--- | :--- |
| **Consultar Estado y Métricas** | `./scripts/status.sh` |
| **Iniciar Servicios** | `./scripts/start.sh` |
| **Detener Servicios de Forma Segura** | `./scripts/stop.sh` |
| **Reiniciar Stack Completo** | `./scripts/restart.sh` |
| **Ver Logs en Tiempo Real** | `docker compose logs -f` |

### 4.2 Verificación de Versiones y Diagnóstico
Para auditar las versiones exactas desplegadas en el entorno:
```bash
# Versiones de Docker y Compose
docker --version
docker compose version

# Versión de PostgreSQL en ejecución
docker exec agrismart-postgres psql -U agrismart_admin -d campamento_agro_db -c "SELECT version();"

# Comprobación de salud HTTP del backend
curl -s http://localhost:8000/health
```

---

## 5. Estrategia de Respaldo y Restauración de Base de Datos

### 5.1 Respaldo Manual o Automatizado
Para generar una copia de seguridad comprimida con sello de tiempo y SHA-256:
```bash
./scripts/backup_db.sh
```
Los respaldos se almacenan localmente en la carpeta `backups/`:
* `campamento_agro_db_YYYYMMDD_HHMMSS.dump`
* `campamento_agro_db_YYYYMMDD_HHMMSS.dump.sha256`

### 5.2 Programación de Respaldo Automático Diario (Cron)
Para respaldar automáticamente todos los días a las 02:00 AM:
```bash
crontab -e
```
Agregar la línea:
```cron
0 2 * * * /home/robinson/Documentos/AgriSmart/scripts/backup_db.sh >> /home/robinson/Documentos/AgriSmart/backups/backup.log 2>&1
```

### 5.3 Procedimiento de Restauración
Para restaurar una copia ante pérdida de datos:
```bash
./scripts/restore_db.sh campamento_agro_db_20261117_153900.dump
```
El script valida la suma de comprobación, finaliza las conexiones concurrentes a `campamento_agro_db` y aplica la reconstrucción limpia mediante `pg_restore`.

---

## 6. Persistencia y Resiliencia ante Reinicios del Servidor

1. **Reinicio de Contenedores**: Todos los servicios en `docker-compose.yml` cuentan con la directiva `restart: unless-stopped`. Si el sistema operativo se reinicia (por ejemplo, tras un corte de luz), el servicio del sistema Docker levantará automáticamente la base de datos y el backend.
2. **Volumen Persistente**: Los datos físicos residen en el volumen Docker nombrado `agrismart_postgres_data` montado en `/var/lib/postgresql/data`. Aunque los contenedores se destruyan con `docker compose down`, los datos nunca se pierden a menos que se use la bandera destructiva `-v`.
