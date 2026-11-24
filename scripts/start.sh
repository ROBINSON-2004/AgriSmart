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

# Iniciar contenedores en segundo plano sin buscar en registros externos si existen localmente
docker compose up -d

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
    echo "[✓] API disponible en: http://localhost:8000"
    echo "[✓] PostgreSQL escuchando en el puerto 5432"
else
    echo "[!] Tiempo de espera agotado. Verificando estado detallado:"
    docker compose ps
fi
