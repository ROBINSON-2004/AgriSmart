#!/usr/bin/env bash
# ==============================================================================
# Script Maestro de Instalación y Despliegue en Servidor Offline
# AgriSmart IoT
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

cd "${ROOT_DIR}"

echo "======================================================================"
echo "          INSTALADOR MAESTRO AGRISMART IOT (MODO OFFLINE)"
echo "======================================================================"

# 1. Otorgar permisos de ejecución a todos los scripts
echo "[1/5] Configurando permisos de ejecución en scripts..."
chmod +x scripts/*.sh scripts/offline/*.sh

# 2. Verificar el entorno
echo "[2/5] Validando compatibilidad del servidor Ubuntu..."
"${ROOT_DIR}/scripts/offline/verify_environment.sh"

# 3. Configurar archivo .env
echo "[3/5] Verificando variables de entorno..."
if [ ! -f .env ]; then
    echo "    -> Creando .env a partir de .env.example..."
    cp .env.example .env
else
    echo "    -> Archivo .env existente detectado."
fi

# 4. Cargar imágenes si existe el paquete bundle
BUNDLE_FILE="${ROOT_DIR}/docker_images_bundle/agrismart-docker-images.tar.gz"
if [ -f "${BUNDLE_FILE}" ]; then
    echo "[4/5] Paquete de imágenes detectado. Cargando en Docker..."
    "${ROOT_DIR}/scripts/offline/load_images.sh" "${BUNDLE_FILE}"
else
    echo "[4/5] No se encontró bundle local en docker_images_bundle/. Verificando imágenes existentes..."
    if ! docker images --format '{{.Repository}}:{{.Tag}}' | grep -q "postgres:16-alpine"; then
        echo "[!] Advertencia: Imagen postgres:16-alpine no encontrada localmente."
    fi
fi

# 5. Iniciar la infraestructura
echo "[5/5] Levantando servicios mediante Docker Compose..."
"${ROOT_DIR}/scripts/start.sh"

echo ""
echo "======================================================================"
echo "[✓] INSTALACIÓN Y ARRANQUE DE INFRAESTRUCTURA COMPLETADOS"
echo "======================================================================"
echo "Para consultar el estado:  ./scripts/status.sh"
echo "Para realizar un respaldo: ./scripts/backup_db.sh"
echo "Para detener el sistema:   ./scripts/stop.sh"
echo "======================================================================"
