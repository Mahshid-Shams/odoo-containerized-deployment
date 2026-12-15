#!/usr/bin/env bash

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

umask 077

if ! command -v gpg >/dev/null 2>&1; then
    echo "Error: GnuPG is not installed."
    exit 1
fi

if [[ ! -f .env ]]; then
    echo "Error: Local .env file not found."
    exit 1
fi

if [[ -e credentials.env.gpg ]]; then
    echo "Error: Encrypted credentials file already exists."
    exit 1
fi

gpg --symmetric \
    --cipher-algo AES256 \
    --output credentials.env.gpg \
    .env

echo "Credentials encrypted successfully."
echo "Encrypted file: credentials.env.gpg"
