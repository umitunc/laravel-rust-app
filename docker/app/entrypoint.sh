#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Laravel for Rust - Container Entrypoint
# Ensures runtime directories exist, validates APP_KEY, waits for dependencies,
# and executes the requested command cleanly via `exec` for SIGTERM handling.
# ==============================================================================

# Ensure required storage subdirectories exist
mkdir -p /app/storage/app/private /app/storage/app/public /app/storage/logs

# Check that APP_KEY is set when running the application server or worker
if [ -z "${APP_KEY:-}" ]; then
    echo "[entrypoint] WARNING: APP_KEY is not set. Run setup script or generate one with 'key:generate --show'." >&2
fi

# Wait for TCP dependency if WAIT_FOR_HOSTS is provided (e.g., "postgres:5432 valkey:6379")
if [ -n "${WAIT_FOR_HOSTS:-}" ]; then
    for host_port in $WAIT_FOR_HOSTS; do
        host="${host_port%%:*}"
        port="${host_port##*:}"
        echo "[entrypoint] Waiting for ${host}:${port}..."
        for i in $(seq 1 30); do
            if (echo > "/dev/tcp/${host}/${port}") >/dev/null 2>&1; then
                echo "[entrypoint] ${host}:${port} is ready."
                break
            fi
            if [ "$i" -eq 30 ]; then
                echo "[entrypoint] ERROR: Timed out waiting for ${host}:${port}." >&2
                exit 1
            fi
            sleep 1
        done
    done
fi

# In development mode, if Cargo.toml is missing in /app, print helpful guidance
if [ "${APP_ENV:-local}" != "production" ] && [ ! -f "/app/Cargo.toml" ]; then
    echo "[entrypoint] ERROR: No Laravel for Rust project found in ./app (missing Cargo.toml)." >&2
    echo "[entrypoint] Run './scripts/setup.sh' (or '.\scripts\setup.ps1' on Windows) to scaffold one." >&2
    exit 1
fi

exec "$@"
