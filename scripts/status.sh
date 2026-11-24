#!/usr/bin/env bash
# ==============================================================================
# Script de Estado y Diagnóstico - AgriSmart IoT Offline
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

cd "${ROOT_DIR}"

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
if curl -s -f http://localhost:8000/health > /dev/null 2>&1; then
    echo "[✓] Backend responde correctamente: HTTP 200 OK"
    curl -s http://localhost:8000/health | python3 -m json.tool 2>/dev/null || curl -s http://localhost:8000/health
    echo ""
else
    echo "[!] Alerta: El backend no responde en http://localhost:8000/health"
fi

echo ""
echo "--- [4] ESTADO DE LA BASE DE DATOS (campamento_agro_db) ---"
if docker exec agrismart-postgres pg_isready -U agrismart_admin -d campamento_agro_db > /dev/null 2>&1; then
    echo "[✓] PostgreSQL 16 listo y aceptando conexiones."
else
    echo "[!] Error de conexión a PostgreSQL."
fi
