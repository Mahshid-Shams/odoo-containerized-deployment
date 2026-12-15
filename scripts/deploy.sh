#!/usr/bin/env bash

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

umask 077

if [[ ! -f .env ]]; then
    echo "Error: Local .env file not found."
    exit 1
fi

source .env

if [[ -z "${POSTGRES_PASSWORD:-}" ||
      "$POSTGRES_PASSWORD" == "CHANGE_ME" ||
      -z "${ODOO_MASTER_PASSWORD:-}" ||
      "$ODOO_MASTER_PASSWORD" == "CHANGE_ME" ]]; then
    echo "Error: Configure secure passwords in .env."
    exit 1
fi

if ! command -v podman >/dev/null 2>&1; then
    echo "Error: Podman is not installed."
    exit 1
fi

for name in odoo-base odoo-oca; do
    if podman pod exists "${name}-pod"; then
        echo "Error: ${name}-pod already exists."
        exit 1
    fi
done

deploy_environment() {
    local name="$1"
    local image="$2"
    local database="$3"
    local port="$4"

    echo "Deploying $name..."

    printf '%s' "$POSTGRES_PASSWORD" |
        podman secret create "${name}-db-password" -

    printf '[options]\nadmin_passwd = %s\naddons_path = /mnt/extra-addons\ndata_dir = /var/lib/odoo\n' \
        "$ODOO_MASTER_PASSWORD" |
        podman secret create "${name}-config" -

    podman volume create "${name}-postgres-data"
    podman volume create "${name}-filestore"

    podman pod create \
        --name "${name}-pod" \
        --publish "127.0.0.1:${port}:8069"

    podman run -d \
        --name "${name}-postgres" \
        --pod "${name}-pod" \
        --secret "${name}-db-password" \
        -e POSTGRES_USER="$POSTGRES_USER" \
        -e POSTGRES_PASSWORD_FILE="/run/secrets/${name}-db-password" \
        -e POSTGRES_DB="$database" \
        -v "${name}-postgres-data:/var/lib/postgresql/data" \
        "$POSTGRES_IMAGE"

    echo "Waiting for PostgreSQL..."

    local ready=false

    for attempt in {1..30}; do
        if podman exec "${name}-postgres" \
            pg_isready -h 127.0.0.1 \
            -U "$POSTGRES_USER" -d "$database"; then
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
        --secret "${name}-db-password,mode=0444" \
        --secret "${name}-config,target=/etc/odoo/odoo.conf,mode=0444" \
        -e HOST=127.0.0.1 \
        -e PORT=5432 \
        -e USER="$POSTGRES_USER" \
        -e PASSWORD_FILE="/run/secrets/${name}-db-password" \
        -v "${name}-filestore:/var/lib/odoo" \
        "$image" \
        odoo --database="$database" --init=base

    echo "$name containers started on http://localhost:$port"
}

deploy_environment "odoo-base" "$BASE_IMAGE" "$BASE_DB_NAME" "$BASE_HTTP_PORT"
deploy_environment "odoo-oca" "$OCA_IMAGE" "$OCA_DB_NAME" "$OCA_HTTP_PORT"

podman pod ps
