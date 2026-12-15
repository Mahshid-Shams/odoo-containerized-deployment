#!/usr/bin/env bash

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

if [[ ! -f .env ]]; then
    echo "Error: Local .env file not found."
    exit 1
fi

source .env

check_environment() {
    local name="$1"
    local database="$2"
    local port="$3"

    echo "Checking $name..."

    echo "PostgreSQL status:"
    podman exec "${name}-postgres" \
        pg_isready -h 127.0.0.1 \
        -U "$POSTGRES_USER" \
        -d "$database" || return 1

    echo "Odoo HTTP status:"
    curl --fail --silent --show-error \
        --location --max-time 15 \
        --output /dev/null \
        --write-out "HTTP %{http_code}\n" \
        "http://127.0.0.1:${port}/web/login" || return 1

    echo "$name health checks passed."
    echo
}

FAILED=0

check_environment "odoo-base" "$BASE_DB_NAME" "$BASE_HTTP_PORT" || FAILED=1
check_environment "odoo-oca" "$OCA_DB_NAME" "$OCA_HTTP_PORT" || FAILED=1

if [[ "$FAILED" -ne 0 ]]; then
    echo "One or more health checks failed."
    exit 1
fi

echo "All health checks passed."
