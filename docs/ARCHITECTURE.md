# Architecture Deep Dive

This document explains the container topology, caching strategy, networking, and lifecycle design of `laravel-rust-docker`.

## 1. Multi-Stage Dockerfile (`docker/app/Dockerfile`)

The Dockerfile is split into two primary targets:

- **`dev` target** (used automatically by `compose.override.yaml`):
  - Built on `rust:1.99-bookworm` + Node.js 22 LTS + Laravel CLI + `cargo-watch`.
  - Mounts your local `./app` directory into `/app` and stores Cargo's registry, git cache, and `target/` in named Docker volumes so incremental rebuilds remain fast.
- **`production` target** (used by `compose.prod.yaml`):
  - Uses `cargo-chef` (`planner` -> `cacher`) to compile and cache third-party Rust dependencies separately from your application source.
  - Builds frontend assets in `frontend-builder` (`npm run build` or `npm run build:ssr` when `BUILD_SSR=true`).
  - Copies only the compiled release binary (`/usr/local/bin/laravel-app`), `public/`, `resources/views/`, `bootstrap/`, and `storage/` into a minimal `debian:bookworm-slim` image running as non-root user `laravel` (UID `1000`).

## 2. Startup & Dependency Ordering

1. **`postgres`** and **`valkey`** start and pass their native healthchecks (`pg_isready` and `valkey-cli ping`).
2. **`migrate`** runs once (`migrate --force`) and exits with code `0`.
3. **`app`**, **`queue`**, and **`scheduler`** start only after `migrate` reports `service_completed_successfully`.

## 3. Valkey / Redis Database Isolation

Following Laravel for Rust's Redis conventions:
- `REDIS_DB=0` is used for `default` connections and **queued jobs**.
- `REDIS_CACHE_DB=1` is used for **cache** storage.

Flushing the cache (`CACHE_STORE=redis`) will never wipe pending background jobs.

## 4. Graceful Shutdown

- `app` runs behind `tini` (PID 1) and uses `entrypoint.sh` with `exec "$@"`, ensuring `SIGTERM` reaches the Axum/Tokio server directly.
- `SERVER_SHUTDOWN_TIMEOUT=20` gives active HTTP requests 20 seconds to complete before `stop_grace_period: 30s` expires.
- `scheduler.sh` traps `SIGTERM`/`SIGINT` and exits cleanly within 1 second.
