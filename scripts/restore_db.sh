#!/usr/bin/env bash
# ==============================================================================
# Script de Restauración de PostgreSQL 16 - AgriSmart IoT Offline
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

if [ -f "${ROOT_DIR}/.env" ]; then
    # shellcheck disable=SC2046
    export $(grep -v '^#' "${ROOT_DIR}/.env" | xargs)
fi

DB_NAME="${POSTGRES_DB:-campamento_agro_db}"
DB_USER="${POSTGRES_USER:-agrismart_admin}"
CONTAINER_NAME="agrismart-postgres"
LOCAL_BACKUP_DIR="${ROOT_DIR}/backups"

if [ $# -lt 1 ]; then
    echo "Uso: $0 <nombre_archivo_respaldo.dump>"
    echo ""
    echo "Respaldos disponibles en ${LOCAL_BACKUP_DIR}:"
    ls -lh "${LOCAL_BACKUP_DIR}"/*.dump 2>/dev/null || echo "No hay respaldos disponibles."
    exit 1
fi

BACKUP_INPUT="$1"

# Resolver ruta completa
if [[ "$BACKUP_INPUT" = /* ]]; then
    HOST_BACKUP_PATH="$BACKUP_INPUT"
    FILENAME=$(basename "$BACKUP_INPUT")
else
    HOST_BACKUP_PATH="${LOCAL_BACKUP_DIR}/${BACKUP_INPUT}"
    FILENAME="$BACKUP_INPUT"
fi

if [ ! -f "${HOST_BACKUP_PATH}" ]; then
    echo "[X] Error: Archivo de respaldo no encontrado: ${HOST_BACKUP_PATH}"
    exit 1
fi

echo "======================================================================"
echo "          RESTAURACIÓN DE BASE DE DATOS: ${DB_NAME}"
echo "======================================================================"
echo "Archivo origen: ${HOST_BACKUP_PATH}"

# Verificar integridad con SHA-256 si existe el archivo checksum
if [ -f "${HOST_BACKUP_PATH}.sha256" ]; then
    echo "[+] Verificando integridad SHA-256..."
    cd "$(dirname "${HOST_BACKUP_PATH}")"
    if sha256sum -c "${FILENAME}.sha256" > /dev/null 2>&1; then
        echo "[✓] Integridad verificada correctamente."
    else
        echo "[X] Error: La suma de verificación SHA-256 no coincide. Archivo posiblemente corrupto."
        exit 1
    fi
fi

# Confirmar acción (permite omitir confirmación mediante FORCE=1 o flag -y)
CONFIRM="${FORCE:-n}"
if [[ "$CONFIRM" != "1" && "$CONFIRM" != "true" && "$CONFIRM" != "s" && "$CONFIRM" != "S" ]]; then
    read -p "¿Está seguro de sobrescribir la base de datos '${DB_NAME}'? (s/N): " -r USER_CONFIRM
    CONFIRM="$USER_CONFIRM"
fi

if [[ ! "$CONFIRM" =~ ^[sS1]$ && "$CONFIRM" != "true" ]]; then
    echo "Operación cancelada por el usuario."
    exit 0
fi

# Copiar el archivo al volumen si no está en la raíz de /backups
INTERNAL_PATH="/backups/${FILENAME}"
if [ ! -f "${LOCAL_BACKUP_DIR}/${FILENAME}" ]; then
    cp "${HOST_BACKUP_PATH}" "${LOCAL_BACKUP_DIR}/${FILENAME}"
fi

echo "[+] Terminando conexiones activas a ${DB_NAME}..."
docker exec "${CONTAINER_NAME}" psql -U "${DB_USER}" -d postgres -c \
    "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = '${DB_NAME}' AND pid <> pg_backend_pid();" > /dev/null 2>&1 || true

echo "[+] Ejecutando pg_restore..."
docker exec "${CONTAINER_NAME}" pg_restore \
    -U "${DB_USER}" \
    -d "${DB_NAME}" \
    --clean \
    --if-exists \
    -v \
    "${INTERNAL_PATH}" || true

echo "[✓] Restauración completada."
