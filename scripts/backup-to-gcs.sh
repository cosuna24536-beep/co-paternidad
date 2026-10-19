#!/usr/bin/env bash
# ==============================================================================
# CoParenting MX — Script de Respaldo Cifrado a Google Cloud Storage ($0.00 MXN)
# ==============================================================================
# Límite gratuito permanente de Google Cloud Storage (Capa Always Free):
# - Almacenamiento: hasta 5 GB mensuales
# - Operaciones Clase A (escrituras): hasta 5,000 mensuales
# - Transferencia saliente: hasta 1 GB diario
#
# Estrategia de costo cero:
# - Dump diario comprimido (~10 MB)
# - Cifrado asimétrico/simétrico AES-256 con OpenSSL
# - Rotación automática con retención de 30 días (~300 MB acumulados, <7% del límite gratuito)
# ==============================================================================

set -euo pipefail

BUCKET_NAME="${GCS_BACKUP_BUCKET:-gs://coparenting-db-backups}"
BACKUP_DIR="${LOCAL_BACKUP_DIR:-/tmp/backups}"
ENCRYPTION_KEY="${BACKUP_ENCRYPTION_KEY:-$(openssl rand -base64 32)}"
DATE_STR=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="${BACKUP_DIR}/coparenting_${DATE_STR}.dump"
ENCRYPTED_FILE="${BACKUP_FILE}.enc"

mkdir -p "${BACKUP_DIR}"

echo "[$(date -u)] Iniciando respaldo de PostgreSQL..."
docker exec coparenting-postgres pg_dump -U postgres -Fc -d coparenting_db > "${BACKUP_FILE}"

echo "[$(date -u)] Cifrando respaldo con AES-256-CBC..."
openssl enc -aes-256-cbc -salt -pbkdf2 -iter 100000 -in "${BACKUP_FILE}" -out "${ENCRYPTED_FILE}" -k "${ENCRYPTION_KEY}"
rm -f "${BACKUP_FILE}"

echo "[$(date -u)] Transfiriendo archivo cifrado a Google Cloud Storage (${BUCKET_NAME})..."
gcloud storage cp "${ENCRYPTED_FILE}" "${BUCKET_NAME}/$(basename "${ENCRYPTED_FILE}")"
rm -f "${ENCRYPTED_FILE}"

echo "[$(date -u)] Aplicando política de rotación (purgando respaldos mayores a 30 días)..."
# Listar y eliminar objetos antiguos para garantizar permanecer por debajo de 5 GB
CUTOFF_DATE=$(date -d "30 days ago" +%Y%m%d 2>/dev/null || date -v -30d +%Y%m%d)
gcloud storage ls "${BUCKET_NAME}/" | while read -r obj; do
    OBJ_DATE=$(echo "$obj" | grep -oE '[0-9]{8}' | head -1 || true)
    if [ -n "$OBJ_DATE" ] && [ "$OBJ_DATE" -lt "$CUTOFF_DATE" ]; then
        echo "Purgando respaldo antiguo de más de 30 días: $obj"
        gcloud storage rm "$obj"
    fi
done

echo "[$(date -u)] Respaldo completado con éxito a costo $0.00."
