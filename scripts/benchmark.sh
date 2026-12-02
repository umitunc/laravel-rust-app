#!/usr/bin/env bash
set -euo pipefail

CONCURRENCY="${1:-50}"
DURATION="${2:-5}"

echo "Starting Laravel for Rust + PHP/Laravel benchmark stack (laravel-rust-docker)..."
docker compose --profile benchmark up -d >/dev/null

echo "Waiting for Laravel for Rust (http://127.0.0.1:8000/up)..."
for _ in $(seq 1 30); do
  if curl -fsS http://127.0.0.1:8000/up >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

echo "Waiting for PHP/Laravel baseline (http://127.0.0.1:8085/up)..."
for _ in $(seq 1 20); do
  if curl -fsS http://127.0.0.1:8085/up >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

node benchmark/stress.mjs --concurrency "$CONCURRENCY" --duration "$DURATION"

