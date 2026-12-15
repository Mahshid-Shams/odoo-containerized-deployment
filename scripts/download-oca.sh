#!/usr/bin/env bash

set -euo pipefail

ODOO_VERSION="19.0"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ADDONS_DIR="$PROJECT_DIR/oca-modules"

mkdir -p "$ADDONS_DIR"

REPOSITORIES=(
    "server-tools"
    "server-ux"
    "partner-contact"
)

for repo in "${REPOSITORIES[@]}"; do
    echo "Downloading OCA repository: $repo"

    TEMP_DIR="$(mktemp -d)"

    git clone --depth 1 \
        --branch "$ODOO_VERSION" \
        "https://github.com/OCA/${repo}.git" \
        "$TEMP_DIR"

    for module in "$TEMP_DIR"/*/; do
        if [[ -f "$module/__manifest__.py" ]]; then
            cp -a "$module" "$ADDONS_DIR/"
        fi
    done

    rm -rf -- "$TEMP_DIR"
done

echo "OCA module download completed."
echo "Modules directory: $ADDONS_DIR"
