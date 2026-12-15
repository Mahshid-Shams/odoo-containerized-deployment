#!/usr/bin/env bash

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

BASE_IMAGE="localhost/odoo-base:dev"
OCA_IMAGE="localhost/odoo-oca:dev"

if ! command -v buildah >/dev/null 2>&1; then
    echo "Error: Buildah is not installed."
    exit 1
fi

echo "Downloading OCA modules..."
bash scripts/download-oca.sh

echo "Building base Odoo image..."
buildah bud \
    --tag "$BASE_IMAGE" \
    --file Containerfile .

echo "Building OCA-enabled Odoo image..."
buildah bud \
    --pull-never \
    --tag "$OCA_IMAGE" \
    --file Containerfile.oca .

echo "Image builds completed successfully."
buildah images
