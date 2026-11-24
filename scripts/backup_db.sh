#!/usr/bin/env bash
# ==============================================================================
# Script de Respaldo Automatizado de PostgreSQL 16 - AgriSmart IoT Offline
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

# Cargar variables del entorno
if [ -f "${ROOT_DIR}/.env" ]; then
    # shellcheck disable=SC2046
    export $(grep -v '^#' "${ROOT_DIR}/.env" | xargs)
fi

DB_NAME="${POSTGRES_DB:-campamento_agro_db}"
DB_USER="${POSTGRES_USER:-agrismart_admin}"
CONTAINER_NAME="agrismart-postgres"
RETENTION_DAYS="${BACKUP_RETENTION_DAYS:-30}"
LOCAL_BACKUP_DIR="${ROOT_DIR}/backups"

mkdir -p "${LOCAL_BACKUP_DIR}"

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BACKUP_FILENAME="${DB_NAME}_${TIMESTAMP}.dump"
INTERNAL_BACKUP_PATH="/backups/${BACKUP_FILENAME}"
HOST_BACKUP_PATH="${LOCAL_BACKUP_DIR}/${BACKUP_FILENAME}"

echo "======================================================================"
echo "          INICIANDO RESPALDO DE BASE DE DATOS: ${DB_NAME}"
echo "======================================================================"

# Verificar que el contenedor esté corriendo
if ! docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    echo "[X] Error: El contenedor ${CONTAINER_NAME} no se encuentra en ejecución."
    exit 1
fi

echo "[+] Ejecutando pg_dump en formato binario comprimido..."
docker exec "${CONTAINER_NAME}" pg_dump \
    -U "${DB_USER}" \
    -d "${DB_NAME}" \
    -F c \
    -b \
    -v \
    -f "${INTERNAL_BACKUP_PATH}"

# Generar checksum para verificación de integridad offline
echo "[+] Generando suma de verificación SHA-256..."
cd "${LOCAL_BACKUP_DIR}"
sha256sum "${BACKUP_FILENAME}" > "${BACKUP_FILENAME}.sha256"

BACKUP_SIZE=$(du -h "${HOST_BACKUP_PATH}" | cut -f1)
echo "[✓] Respaldo completado exitosamente:"
echo "    - Archivo: ${HOST_BACKUP_PATH} (${BACKUP_SIZE})"
echo "    - Checksum: ${HOST_BACKUP_PATH}.sha256"

# Rotación de respaldos antiguos
echo "[+] Aplicando política de retención (${RETENTION_DAYS} días)..."
find "${LOCAL_BACKUP_DIR}" -name "${DB_NAME}_*.dump*" -mtime "+${RETENTION_DAYS}" -delete
echo "[✓] Limpieza completada. Copias antiguas depuradas."
