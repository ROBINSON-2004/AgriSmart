#!/usr/bin/env bash
# ==============================================================================
# Script para Descargar Paquetes Python Offline (Wheelhouse)
# EJECUTAR EN MÁQUINA CON ACCESO A INTERNET
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"
WHEELHOUSE_DIR="${ROOT_DIR}/backend/wheelhouse"
REQ_FILE="${ROOT_DIR}/backend/requirements.txt"

mkdir -p "${WHEELHOUSE_DIR}"

echo "======================================================================"
echo "          DESCARGANDO PAQUETES PYTHON PARA MODO OFFLINE"
echo "======================================================================"
echo "Destino: ${WHEELHOUSE_DIR}"
echo "Requerimientos: ${REQ_FILE}"

if command -v pip3 > /dev/null 2>&1; then
    PIP_CMD="pip3"
elif command -v pip > /dev/null 2>&1; then
    PIP_CMD="pip"
else
    echo "[i] Pip no detectado en el host. Utilizando contenedor oficial python:3.11-slim..."
    docker run --rm \
        -v "${ROOT_DIR}/backend:/backend_dir" \
        python:3.11-slim-bookworm \
        pip download --dest /backend_dir/wheelhouse -r /backend_dir/requirements.txt
    PIP_CMD=""
fi

if [ -n "${PIP_CMD}" ]; then
    ${PIP_CMD} download \
        --dest "${WHEELHOUSE_DIR}" \
        --only-binary=:all: \
        --python-version 311 \
        --platform manylinux_2_28_x86_64 \
        --implementation cp \
        --abi cp311 \
        -r "${REQ_FILE}" || {
            echo "[!] Fallback a descarga estándar del intérprete actual..."
            ${PIP_CMD} download --dest "${WHEELHOUSE_DIR}" -r "${REQ_FILE}"
        }
fi

echo "[✓] Paquetes descargados en ${WHEELHOUSE_DIR}:"
ls -lh "${WHEELHOUSE_DIR}"
