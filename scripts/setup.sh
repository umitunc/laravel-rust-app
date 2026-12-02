#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Laravel for Rust - One-Click Docker Setup (macOS / Linux)
# Usage: ./scripts/setup.sh [--yes] [--profile <name>]
# ==============================================================================

AUTO_YES=false
PROFILES=()

while [[ $# -gt 0 ]]; do
    case "$1" in
        -y|--yes)
            AUTO_YES=true
            shift
            ;;
        --profile)
            PROFILES+=("--profile" "$2")
            shift 2
            ;;
        *)
            echo "Unknown option: $1" >&2
            exit 1
            ;;
    esac
done

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

echo ""
echo "=========================================================="
echo "  Laravel for Rust - One-Click Docker Compose Setup"
echo "=========================================================="
echo ""

# 1. Verify Docker & Docker Compose v2
if ! command -v docker >/dev/null 2>&1; then
    echo "[ERROR] Docker is not installed. Install Docker Desktop or Docker Engine first." >&2
    exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
    echo "[ERROR] Docker Compose v2 is required ('docker compose')." >&2
    exit 1
fi

if ! docker info >/dev/null 2>&1; then
    echo "[ERROR] Docker daemon is not running. Start Docker and try again." >&2
    exit 1
fi

# 2. Create .env from .env.example
if [ ! -f ".env" ]; then
    cp .env.example .env
    echo "[OK] Created .env from .env.example"
else
    echo "[OK] Found existing .env"
fi

# 3. Generate APP_KEY if empty
CURRENT_KEY=$(grep -E '^APP_KEY=' .env | cut -d '=' -f2- || true)
if [ -z "$CURRENT_KEY" ]; then
    if command -v openssl >/dev/null 2>&1; then
        NEW_KEY="base64:$(openssl rand -base64 32)"
    else
        NEW_KEY="base64:$(head -c 32 /dev/urandom | base64)"
    fi
    if [[ "$OSTYPE" == "darwin"* ]]; then
        sed -i '' "s|^APP_KEY=.*|APP_KEY=${NEW_KEY}|" .env
    else
        sed -i "s|^APP_KEY=.*|APP_KEY=${NEW_KEY}|" .env
    fi
    echo "[OK] Generated cryptographically secure APP_KEY"
else
    echo "[OK] APP_KEY already configured"
fi

# 4. Check for Laravel for Rust application in ./app
if [ ! -f "./app/Cargo.toml" ]; then
    echo ""
    echo "[INFO] No Laravel for Rust application found in ./app."
    if command -v laravel >/dev/null 2>&1; then
        DO_SCAFFOLD="y"
        if [ "$AUTO_YES" = false ]; then
            read -r -p "Scaffold a new Laravel for Rust app in ./app using 'laravel new --rust'? [Y/n] " DO_SCAFFOLD
        fi
        if [[ "${DO_SCAFFOLD:-Y}" =~ ^[Yy]$ ]]; then
            laravel new app --rust
            echo "[OK] Scaffolded Laravel for Rust application in ./app"
        fi
    else
        echo "[INFO] Tip: Install the Laravel CLI or copy your existing app into ./app:"
        echo "       curl -fsSL https://laravel.com/install.sh | sh"
        echo "       laravel new app --rust"
        echo ""
        echo "[INFO] Starting database & Valkey services so your environment is ready..."
        docker compose up -d postgres valkey
        echo "[OK] Postgres & Valkey are running. Add your app to ./app and run 'docker compose up -d --build'."
        exit 0
    fi
fi

# 5. Start full stack
echo ""
echo "[INFO] Building and starting Docker Compose stack..."
docker compose "${PROFILES[@]}" up -d --build

echo ""
echo "=========================================================="
echo "  Setup Complete!"
echo "=========================================================="
echo "  App URL:      http://localhost:$(grep -E '^APP_PORT=' .env | cut -d '=' -f2- || echo 8000)"
echo "  Health Check: http://localhost:$(grep -E '^APP_PORT=' .env | cut -d '=' -f2- || echo 8000)/up"
echo "  View Logs:    docker compose logs -f app queue scheduler"
echo "=========================================================="
