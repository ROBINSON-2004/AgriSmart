#!/usr/bin/env bash
set -euo pipefail

echo "[AgriSmart] Verificando conexión y ejecutando migraciones Alembic..."

MAX_RETRIES=15
RETRY=0
until alembic upgrade head; do
    RETRY=$((RETRY + 1))
    if [ "${RETRY}" -ge "${MAX_RETRIES}" ]; then
        echo "[AgriSmart][ERROR] No se pudieron aplicar las migraciones después de ${MAX_RETRIES} intentos."
        exit 1
    fi
    echo "[AgriSmart] Esperando base de datos (${RETRY}/${MAX_RETRIES})..."
    sleep 2
done

echo "[AgriSmart] Migraciones aplicadas correctamente. Iniciando Uvicorn..."
exec uvicorn app.main:app --host 0.0.0.0 --port 8000
