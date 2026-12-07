#!/usr/bin/env bash
# ==============================================================================
# Script de Inicio de Servicios - AgriSmart IoT Offline
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

cd "${ROOT_DIR}"

echo "======================================================================"
echo "          INICIANDO STACK AGRISMART IOT (MODO OFFLINE)"
echo "======================================================================"

# Verificar existencia de archivo .env
if [ ! -f .env ]; then
    echo "[!] Advertencia: Archivo .env no encontrado. Copiando desde .env.example..."
    cp .env.example .env
fi

# Cargar variables de entorno
set -a
# shellcheck disable=SC1091
source .env
set +a

HOST_DISPLAY="${HOST_IP:-localhost}"
API_PORT="${BACKEND_PORT:-8000}"
PG_PORT="${POSTGRES_PORT:-5432}"
BE_IMAGE="${BACKEND_IMAGE_TAG:-agrismart-backend:1.0.0}"

# Iniciar contenedores en segundo plano (sin reconstruir si la imagen ya está cargada)
if docker image inspect "${BE_IMAGE}" > /dev/null 2>&1; then
    docker compose up -d --no-build
else
    docker compose up -d
fi

echo ""
echo "[+] Contenedores arrancados. Esperando comprobación de salud..."
echo ""

# Esperar a que el backend reporte estado saludable
MAX_RETRIES=30
COUNTER=0
HEALTHY=false

while [ $COUNTER -lt $MAX_RETRIES ]; do
    STATUS=$(docker inspect --format='{{json .State.Health.Status}}' agrismart-backend 2>/dev/null || echo "\"starting\"")
    if [ "$STATUS" = "\"healthy\"" ]; then
        HEALTHY=true
        break
    fi
    echo -n "."
    sleep 2
    COUNTER=$((COUNTER + 1))
done

echo ""
if [ "$HEALTHY" = true ]; then
    echo "[✓] Todos los servicios se encuentran en estado HEALTHY."
    echo "[✓] API disponible en:       http://${HOST_DISPLAY}:${API_PORT}"
    echo "[✓] Panel Admin en:          http://${HOST_DISPLAY}:${API_PORT}/admin"
    echo "[✓] Documentación API en:    http://${HOST_DISPLAY}:${API_PORT}/docs"
    echo "[✓] PostgreSQL en puerto:    ${PG_PORT}"
else
    echo "[!] Tiempo de espera agotado. Verificando estado detallado:"
    docker compose ps
    docker compose logs --tail=30 backend
fi
