#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Laravel for Rust - Graceful Scheduler Loop
# Runs `schedule:run` every 60 seconds and handles SIGTERM/SIGINT cleanly.
# ==============================================================================

RUNNING=true

handle_signal() {
    echo "[scheduler] Received shutdown signal. Stopping gracefully..."
    RUNNING=false
}

trap handle_signal SIGTERM SIGINT

# Determine binary/command to invoke
if [ -x "/usr/local/bin/laravel-app" ]; then
    APP_CMD="/usr/local/bin/laravel-app"
elif command -v cargo >/dev/null 2>&1 && [ -f "/app/Cargo.toml" ]; then
    APP_CMD="cargo run --quiet --"
else
    echo "[scheduler] ERROR: Neither /usr/local/bin/laravel-app nor /app/Cargo.toml found." >&2
    exit 1
fi

echo "[scheduler] Starting Laravel for Rust scheduler loop (60s interval)..."

while [ "$RUNNING" = true ]; do
    $APP_CMD schedule:run || echo "[scheduler] schedule:run exited with non-zero status ($?)" >&2

    # Sleep in 1s increments so SIGTERM is handled within 1 second
    for _ in $(seq 1 60); do
        if [ "$RUNNING" = false ]; then
            break
        fi
        sleep 1
    done
done

echo "[scheduler] Stopped."
