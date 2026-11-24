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

echo "======================================================================"
echo "          EMPAQUETANDO IMÁGENES DOCKER PARA DESPLIEGUE OFFLINE"
echo "======================================================================"

echo "[1/4] Descargando imagen oficial de PostgreSQL 16..."
docker pull postgres:16-alpine

echo "[2/4] Construyendo imagen local del backend FastAPI (Python 3.11)..."
docker compose build backend

echo "[3/4] Exportando y comprimiendo imágenes en ${BUNDLE_FILE}..."
docker save postgres:16-alpine agrismart-backend:1.0.0 | gzip -c > "${BUNDLE_FILE}"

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
