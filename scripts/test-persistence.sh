#!/usr/bin/env bash

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

if [[ ! -f .env ]]; then
    echo "Error: Local .env file not found."
    exit 1
fi

source .env

test_persistence() {
    local name="$1"
    local database="$2"
    local marker
    marker="$(date +%s)-$RANDOM"

    echo "Testing persistence for $name..."

    podman exec "${name}-postgres" \
        psql -U "$POSTGRES_USER" -d "$database" \
        -v ON_ERROR_STOP=1 \
        -c "CREATE TABLE IF NOT EXISTS persistence_test (marker TEXT);
            INSERT INTO persistence_test VALUES ('$marker');"

    podman exec "${name}-app" \
        sh -c 'printf "%s" "$1" > /var/lib/odoo/persistence-test.txt' \
        sh "$marker"

    echo "Stopping pod..."
    podman pod stop "${name}-pod"

    echo "Starting pod..."
    podman pod start "${name}-pod"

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
        echo "Error: PostgreSQL did not become ready."
        return 1
    fi

    local db_result
    db_result="$(podman exec "${name}-postgres" \
        psql -U "$POSTGRES_USER" -d "$database" \
        -At -c "SELECT marker FROM persistence_test
                WHERE marker='$marker';")"

    local file_result
    file_result="$(podman exec "${name}-app" \
        cat /var/lib/odoo/persistence-test.txt)"

    if [[ "$db_result" != "$marker" ||
          "$file_result" != "$marker" ]]; then
        echo "Persistence test failed."
        return 1
    fi

    echo "Database persistence: PASSED"
    echo "Filestore persistence: PASSED"
    echo
}

test_persistence "odoo-base" "$BASE_DB_NAME"
test_persistence "odoo-oca" "$OCA_DB_NAME"

echo "All persistence tests passed."
