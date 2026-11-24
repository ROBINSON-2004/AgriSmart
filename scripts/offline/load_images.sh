#!/usr/bin/env bash
# ==============================================================================
# Script para Cargar Imágenes Docker Offline desde USB / Almacenamiento Local
# EJECUTAR EN EL SERVIDOR UBUNTU OFFLINE
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"

if [ $# -lt 1 ]; then
    DEFAULT_BUNDLE="${ROOT_DIR}/docker_images_bundle/agrismart-docker-images.tar.gz"
    if [ -f "${DEFAULT_BUNDLE}" ]; then
        BUNDLE_PATH="${DEFAULT_BUNDLE}"
    else
        echo "Uso: $0 <ruta_al_archivo_de_imagenes.tar.gz>"
        echo "Ejemplo: $0 /media/usb/agrismart-docker-images.tar.gz"
        exit 1
    fi
else
    BUNDLE_PATH="$1"
fi

if [ ! -f "${BUNDLE_PATH}" ]; then
    echo "[X] Error: Archivo de imágenes no encontrado en ${BUNDLE_PATH}"
    exit 1
fi

echo "======================================================================"
echo "          CARGANDO IMÁGENES DOCKER EN MODO OFFLINE"
echo "======================================================================"
echo "Archivo origen: ${BUNDLE_PATH}"

# Verificar integridad SHA-256 si el archivo checksum está presente
if [ -f "${BUNDLE_PATH}.sha256" ]; then
    echo "[+] Verificando integridad SHA-256..."
    BUNDLE_DIR=$(dirname "${BUNDLE_PATH}")
    BUNDLE_NAME=$(basename "${BUNDLE_PATH}")
    (cd "${BUNDLE_DIR}" && sha256sum -c "${BUNDLE_NAME}.sha256")
fi

echo "[+] Descomprimiendo y cargando imágenes en Docker Engine..."
if [[ "${BUNDLE_PATH}" == *.gz ]]; then
    gzip -dc "${BUNDLE_PATH}" | docker load
else
    docker load -i "${BUNDLE_PATH}"
fi

echo ""
echo "[✓] Imágenes cargadas exitosamente en el sistema local:"
docker images | grep -E "postgres|agrismart-backend"
echo "======================================================================"
