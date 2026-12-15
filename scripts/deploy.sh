#!/usr/bin/env bash

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

if [[ ! -f .env ]]; then
    echo "Error: Create a local .env file from .env.example first."
    exit 1
fi

source .env

if [[ -z "${POSTGRES_PASSWORD:-}" || "$POSTGRES_PASSWORD" == "CHANGE_ME" ||
      -z "${ODOO_MASTER_PASSWORD:-}" || "$ODOO_MASTER_PASSWORD" == "CHANGE_ME" ]]; then
    echo "Error: Configure secure passwords in .env."
    exit 1
fi

if ! command -v podman >/dev/null 2>&1; then
    echo "Error: Podman is not installed."
    exit 1
fi

deploy_environment() {
    local name="$1"
    local image="$2"
    local database="$3"
    local port="$4"

    echo "Deploying $name..."

    podman volume create "${name}-postgres-data"
    podman volume create "${name}-filestore"

    podman pod create \
        --name "${name}-pod" \
        --publish "127.0.0.1:${port}:8069"

    podman run -d \
        --name "${name}-postgres" \
        --pod "${name}-pod" \
        -e POSTGRES_USER="$POSTGRES_USER" \
        -e POSTGRES_PASSWORD="$POSTGRES_PASSWORD" \
        -e POSTGRES_DB="$database" \
        -v "${name}-postgres-data:/var/lib/postgresql/data" \
        "$POSTGRES_IMAGE"

    echo "Waiting for PostgreSQL..."

    local ready=false

    for attempt in {1..30}; do
        if podman exec "${name}-postgres" \
            pg_isready -h 127.0.0.1 -U "$POSTGRES_USER" -d "$database"; then
            ready=true
            break
        fi
        sleep 2
    done

    if [[ "$ready" != true ]]; then
        echo "Error: PostgreSQL is not ready."
        return 1
    fi

    podman run -d \
        --name "${name}-app" \
        --pod "${name}-pod" \
        -e HOST=127.0.0.1 \
        -e PORT=5432 \
        -e USER="$POSTGRES_USER" \
        -e PASSWORD="$POSTGRES_PASSWORD" \
        -v "${name}-filestore:/var/lib/odoo" \
        "$image" \
        odoo --database="$database" \
        --admin-passwd="$ODOO_MASTER_PASSWORD" \
        --init=base

    echo "$name deployed on http://localhost:$port"
}

deploy_environment "odoo-base" "$BASE_IMAGE" "$BASE_DB_NAME" "$BASE_HTTP_PORT"
deploy_environment "odoo-oca" "$OCA_IMAGE" "$OCA_DB_NAME" "$OCA_HTTP_PORT"

podman pod ps
