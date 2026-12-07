#!/usr/bin/env bash
# ==============================================================================
# Script de Estado y Diagnóstico - AgriSmart IoT Offline
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

cd "${ROOT_DIR}"

if [ -f .env ]; then
    set -a
    # shellcheck disable=SC1091
    source .env
    set +a
fi

API_PORT="${BACKEND_PORT:-8000}"
DB_USER="${POSTGRES_USER:-agrismart_admin}"
DB_NAME="${POSTGRES_DB:-campamento_agro_db}"

echo "======================================================================"
echo "          ESTADO DE LOS SERVICIOS AGRISMART IOT"
echo "======================================================================"

echo ""
echo "--- [1] ESTADO DE CONTENEDORES Y HEALTHCHECKS ---"
docker compose ps

echo ""
echo "--- [2] USO DE RECURSOS (CPU / MEMORIA) ---"
docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}\t{{.BlockIO}}"

echo ""
echo "--- [3] PRUEBA DE CONECTIVIDAD LOCAL HTTP ---"
if curl -s -f "http://localhost:${API_PORT}/health" > /dev/null 2>&1; then
    echo "[✓] Backend responde correctamente: HTTP 200 OK"
    curl -s "http://localhost:${API_PORT}/health" | python3 -m json.tool 2>/dev/null || curl -s "http://localhost:${API_PORT}/health"
    echo ""
else
    echo "[!] Alerta: El backend no responde en http://localhost:${API_PORT}/health"
fi

echo ""
echo "--- [4] ESTADO DE LA BASE DE DATOS (${DB_NAME}) ---"
if docker exec agrismart-postgres pg_isready -U "${DB_USER}" -d "${DB_NAME}" > /dev/null 2>&1; then
    echo "[✓] PostgreSQL 16 listo y aceptando conexiones."
else
    echo "[!] Error de conexión a PostgreSQL."
fi
