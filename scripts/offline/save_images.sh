#!/usr/bin/env bash
# ==============================================================================
# Script para Empaquetar Imágenes Docker para Transferencia Offline (USB)
# EJECUTAR EN MÁQUINA CON ACCESO A INTERNET / DOCKER
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"
OUTPUT_DIR="${ROOT_DIR}/docker_images_bundle"
BUNDLE_FILE="${OUTPUT_DIR}/agrismart-docker-images.tar.gz"

mkdir -p "${OUTPUT_DIR}"
cd "${ROOT_DIR}"

if [ -f .env ]; then
    set -a
    # shellcheck disable=SC1091
    source .env
    set +a
fi

PG_IMAGE="${POSTGRES_IMAGE_TAG:-postgres:16-alpine}"
BE_IMAGE="${BACKEND_IMAGE_TAG:-agrismart-backend:1.0.0}"

echo "======================================================================"
echo "          EMPAQUETANDO IMÁGENES DOCKER PARA DESPLIEGUE OFFLINE"
echo "======================================================================"

echo "[1/4] Verificando imagen oficial de PostgreSQL 16 (${PG_IMAGE})..."
if ! docker image inspect "${PG_IMAGE}" > /dev/null 2>&1; then
    docker pull "${PG_IMAGE}"
else
    echo "    -> Imagen ${PG_IMAGE} disponible localmente."
fi

echo "[2/4] Construyendo imagen local del backend FastAPI (${BE_IMAGE})..."
docker compose build backend

echo "[3/4] Exportando y comprimiendo imágenes en ${BUNDLE_FILE}..."
docker save "${PG_IMAGE}" "${BE_IMAGE}" | gzip -c > "${BUNDLE_FILE}"

echo "[4/4] Generando suma de verificación SHA-256..."
cd "${OUTPUT_DIR}"
sha256sum "$(basename "${BUNDLE_FILE}")" > "$(basename "${BUNDLE_FILE}").sha256"

BUNDLE_SIZE=$(du -h "${BUNDLE_FILE}" | cut -f1)
echo "======================================================================"
echo "[✓] Paquete de imágenes generado con éxito:"
echo "    - Archivo: ${BUNDLE_FILE} (${BUNDLE_SIZE})"
echo "    - Checksum: ${BUNDLE_FILE}.sha256"
echo ""
echo "Instrucciones para transferir por USB:"
echo "1. Copiar la carpeta 'docker_images_bundle' a la memoria USB."
echo "2. En el servidor offline, montar la USB y ejecutar:"
echo "   ./scripts/offline/load_images.sh /ruta/al/usb/agrismart-docker-images.tar.gz"
echo "======================================================================"
