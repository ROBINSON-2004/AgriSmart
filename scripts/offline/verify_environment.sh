#!/usr/bin/env bash
# ==============================================================================
# Script de Verificación de Entorno de Ejecución - AgriSmart IoT
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"

echo "======================================================================"
echo "          DIAGNÓSTICO DE ENTORNO PREVIO AL DESPLIEGUE"
echo "======================================================================"

ERRORS=0

# 1. Sistema Operativo
echo -n "[1] Verificando Sistema Operativo... "
if [ -f /etc/os-release ]; then
    OS_NAME=$(grep -E '^PRETTY_NAME=' /etc/os-release | cut -d= -f2 | tr -d '"')
    echo "OK (${OS_NAME})"
else
    echo "ADVERTENCIA (No se pudo determinar versión de Linux)"
fi

# 2. Docker Engine
echo -n "[2] Verificando Docker Engine... "
if command -v docker > /dev/null 2>&1; then
    DOCKER_VER=$(docker --version | awk '{print $3}' | tr -d ',')
    echo "OK (Versión: ${DOCKER_VER})"
else
    echo "ERROR (Docker no está instalado)"
    ERRORS=$((ERRORS + 1))
fi

# 3. Docker Compose
echo -n "[3] Verificando Docker Compose... "
if docker compose version > /dev/null 2>&1; then
    COMPOSE_VER=$(docker compose version | awk '{print $4}')
    echo "OK (Versión: ${COMPOSE_VER})"
else
    echo "ERROR (Docker Compose no está disponible)"
    ERRORS=$((ERRORS + 1))
fi

# 4. Puertos requeridos (5432 y 8000)
echo -n "[4] Verificando disponibilidad de puertos (5432, 8000)... "
PORTS_BUSY=false
for PORT in 5432 8000; do
    if ss -tuln | grep -q ":${PORT} "; then
        # Verificar si es nuestro propio contenedor
        if docker ps --format '{{.Ports}}' | grep -q ":${PORT}->"; then
            : # Es normal si el contenedor ya corre
        else
            echo ""
            echo "    [!] El puerto ${PORT} ya está ocupado por otro proceso del sistema."
            PORTS_BUSY=true
        fi
    fi
done
if [ "$PORTS_BUSY" = false ]; then
    echo "OK (Puertos libres)"
fi

# 5. Espacio en disco
echo -n "[5] Verificando espacio en disco... "
FREE_KB=$(df -k "${ROOT_DIR}" | awk 'NR==2 {print $4}')
FREE_GB=$((FREE_KB / 1024 / 1024))
if [ "${FREE_GB}" -ge 5 ]; then
    echo "OK (${FREE_GB} GB disponibles)"
else
    echo "ADVERTENCIA (Menos de 5 GB disponibles: ${FREE_GB} GB)"
fi

# 6. Permisos de escritura
echo -n "[6] Verificando permisos en directorios de datos y respaldos... "
if [ -w "${ROOT_DIR}/backups" ] && [ -w "${ROOT_DIR}/database" ]; then
    echo "OK"
else
    echo "ERROR (Permisos insuficientes en directorios locales)"
    ERRORS=$((ERRORS + 1))
fi

echo "======================================================================"
if [ $ERRORS -eq 0 ]; then
    echo "[✓] El entorno cumple con todos los requisitos para despliegue offline."
else
    echo "[X] Se detectaron ${ERRORS} problemas que deben resolverse."
    exit 1
fi
