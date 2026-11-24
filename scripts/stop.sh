#!/usr/bin/env bash
# ==============================================================================
# Script de Apagado Controlado de Servicios - AgriSmart IoT Offline
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

cd "${ROOT_DIR}"

echo "======================================================================"
echo "          DETENIENDO SERVICIOS AGRISMART IOT DE FORMA SEGURA"
echo "======================================================================"

# Detener los contenedores permitiendo a PostgreSQL completar checkpoints
docker compose stop

echo "[✓] Servicios detenidos correctamente. Los volúmenes y datos permanecen intactos."
