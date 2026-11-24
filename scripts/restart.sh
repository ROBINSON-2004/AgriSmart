#!/usr/bin/env bash
# ==============================================================================
# Script de Reinicio de Servicios - AgriSmart IoT Offline
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

cd "${ROOT_DIR}"

"${SCRIPT_DIR}/stop.sh"
echo "[i] Esperando 3 segundos antes del arranque..."
sleep 3
"${SCRIPT_DIR}/start.sh"
