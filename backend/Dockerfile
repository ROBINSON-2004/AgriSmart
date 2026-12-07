FROM python:3.11-slim-bookworm

# Evitar escritura de bytecode .pyc y forzar salida inmediata sin buffer
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PYTHONPATH=/app \
    DEBIAN_FRONTEND=noninteractive

WORKDIR /app

# Instalar dependencias de sistema mínimas requeridas para psycopg2 y healthcheck
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    libpq5 \
    && rm -rf /var/lib/apt/lists/*

# Copiar manifiesto de dependencias y posible wheelhouse offline
COPY requirements.txt /app/
COPY wheelhouse/ /app/wheelhouse/

# Detección automática: Instalar offline desde wheelhouse si hay paquetes, o vía pip si está en build inicial
RUN if [ -d "/app/wheelhouse" ] && [ "$(ls -A /app/wheelhouse 2>/dev/null)" ]; then \
        echo "--> Instalando dependencias en modo OFFLINE desde wheelhouse..."; \
        pip install --no-cache-dir --no-index --find-links=/app/wheelhouse -r requirements.txt; \
    else \
        echo "--> Instalando dependencias desde índice de paquetes..."; \
        pip install --no-cache-dir -r requirements.txt; \
    fi

# Copiar código fuente, migraciones Alembic y script de arranque
COPY alembic.ini /app/alembic.ini
COPY alembic/ /app/alembic/
COPY app/ /app/app/
COPY entrypoint.sh /app/entrypoint.sh

# Crear usuario sin privilegios para ejecución segura
RUN addgroup --system appgroup && adduser --system --ingroup appgroup appuser \
    && chmod +x /app/entrypoint.sh \
    && chown -R appuser:appgroup /app

USER appuser

EXPOSE 8000

# Comprobación de salud interna de Docker
HEALTHCHECK --interval=15s --timeout=5s --start-period=20s --retries=3 \
    CMD curl -f http://localhost:8000/health || exit 1

CMD ["/app/entrypoint.sh"]
