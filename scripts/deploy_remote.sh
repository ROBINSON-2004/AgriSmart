#!/usr/bin/env bash
# ==============================================================================
# Script de Despliegue Remoto vía SSH + Docker - AgriSmart IoT
# Uso: ./scripts/deploy_remote.sh <usuario> [ip_servidor] [directorio_remoto]
# Ejemplo: ./scripts/deploy_remote.sh ubuntu 172.16.40.250 /opt/agrismart
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

if [ $# -lt 1 ]; then
    echo "Uso: $0 <usuario_ssh> [ip_servidor] [directorio_remoto]"
    echo "Ejemplo: $0 ubuntu 172.16.40.250 ~/AgriSmart"
    exit 1
fi

REMOTE_USER="$1"
REMOTE_HOST="${2:-172.16.40.250}"
REMOTE_DIR="${3:-~/AgriSmart}"
SSH_TARGET="${REMOTE_USER}@${REMOTE_HOST}"

cd "${ROOT_DIR}"

BUNDLE_FILE="${ROOT_DIR}/docker_images_bundle/agrismart-docker-images.tar.gz"
if [ ! -f "${BUNDLE_FILE}" ]; then
    echo "[!] No se encontró el paquete de imágenes Docker. Generándolo ahora..."
    "${ROOT_DIR}/scripts/offline/save_images.sh"
fi

echo "======================================================================"
echo "   DESPLIEGUE REMOTO AGRISMART IOT -> ${SSH_TARGET}:${REMOTE_DIR}"
echo "======================================================================"

echo "[1/4] Creando directorio remoto y verificando Docker en ${REMOTE_HOST}..."
ssh "${SSH_TARGET}" "mkdir -p ${REMOTE_DIR}/backups ${REMOTE_DIR}/docker_images_bundle && docker --version && docker compose version"

echo "[2/4] Sincronizando archivos de infraestructura y bundle Docker..."
rsync -avz --progress \
    docker-compose.yml \
    .env \
    .env.example \
    database \
    scripts \
    docker_images_bundle \
    "${SSH_TARGET}:${REMOTE_DIR}/"

echo "[3/4] Cargando imágenes Docker y levantando servicios en ${REMOTE_HOST}..."
ssh "${SSH_TARGET}" "cd ${REMOTE_DIR} && chmod +x scripts/*.sh scripts/offline/*.sh && ./scripts/offline/load_images.sh && ./scripts/start.sh"

echo "[4/4] Verificando salud remota en http://${REMOTE_HOST}:8000/health ..."
if curl -s -f "http://${REMOTE_HOST}:8000/health"; then
    echo ""
    echo "======================================================================"
    echo "[✓] DESPLIEGUE COMPLETADO EXITOSAMENTE EN ${REMOTE_HOST}"
    echo "    - API:         http://${REMOTE_HOST}:8000"
    echo "    - Panel Admin: http://${REMOTE_HOST}:8000/admin"
    echo "    - Docs API:    http://${REMOTE_HOST}:8000/docs"
    echo "======================================================================"
else
    echo ""
    echo "[!] El servicio levantó en el servidor, pero http://${REMOTE_HOST}:8000/health no respondió desde este equipo."
    echo "    Verifique el firewall (UFW) del servidor: sudo ufw allow 8000/tcp"
fi
