<div align="center">

# Laravel for Rust — Docker Compose Starter

**One-click, production-ready Docker Compose infrastructure for [Laravel for Rust](https://laravel.com/rust) (`laravel-rust`)**

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Docker Compose](https://img.shields.io/badge/Docker%20Compose-v2-2496ED?logo=docker&logoColor=white)](compose.yaml)
[![Rust](https://img.shields.io/badge/Rust-1.99%2B-orange?logo=rust&logoColor=white)](docker/app/Dockerfile)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-17-4169E1?logo=postgresql&logoColor=white)](compose.yaml)
[![Valkey](https://img.shields.io/badge/Valkey-8-6C5CE7)](compose.yaml)

[Quick Start](#-one-click-quick-start) · [Services & Profiles](#-services--optional-profiles) · [Queues & Scheduler](#-queues--task-scheduler) · [Production](#-production-deployment) · [FAQ](#-frequently-asked-questions)

</div>

---

**`laravel-rust-docker`** is an open-source, production-grade **Docker Compose** starter template for **Laravel for Rust** (`laravel-rust`, built on Axum and Tokio). It provides a one-click local development environment and a hardened multi-stage production build with **PostgreSQL 17**, **Valkey 8** (Redis-compatible), **automated migrations**, **scalable background queue workers**, **signal-safe task scheduling**, and optional profiles for **MySQL**, **Reverb WebSockets**, **MinIO S3**, **Jaeger OpenTelemetry**, and **Caddy HTTPS**.

---

## Why Use This Repository?

- **Zero-Friction One-Click Setup**: Automatically creates `.env`, generates a cryptographically secure `APP_KEY`, scaffolds a new Laravel for Rust app (if `./app` is empty), runs migrations, and boots the entire stack.
- **Fast Rust Rebuilds (`cargo-chef` + Shared Volumes)**: Uses persistent Docker volumes for `cargo` registry, git dependencies, and `target/` in development, plus `cargo-chef` layer caching for release builds.
- **First-Class Queues & Scheduler**: Runs `queue:work` as an independently scalable container and `schedule:run` in a graceful `SIGTERM`-aware loop—following official Laravel for Rust best practices.
- **Isolated Test Database**: PostgreSQL initialization automatically provisions a dedicated `laravel_testing` database with `uuid-ossp` and `pg_trgm` extensions.
- **Production-Ready Multi-Stage Image**: Compiles your application into a single release binary inside a minimal `debian:bookworm-slim` runtime running as a non-root `laravel` user with `/up` healthchecks.

---

## Architecture

```mermaid
flowchart LR
    Client["Browser / API Client"] --> Proxy["Caddy 2 Reverse Proxy (Prod Profile)"]
    Proxy --> App["Laravel for Rust App (:8000 /up)"]
    Proxy --> Reverb["Reverb WebSockets (:8080, Optional)"]
    Vite["Vite Plus HMR (:5173, Dev)"] -.-> App

    App --> PG["PostgreSQL 17 (Default) / MySQL 8.4"]
    App --> Valkey["Valkey 8 / Redis (DB 0: Queues, DB 1: Cache)"]
    App --> S3["MinIO S3 Storage (Optional)"]
    App -.-> OTEL["Jaeger OTLP Tracing (Optional)"]

    Migrate["Init: migrate --force"] --> PG
    Queue["Queue Worker (queue:work)"] --> PG
    Queue --> Valkey
    Scheduler["Scheduler (schedule:run / 60s)"] --> PG
    Scheduler --> Valkey
```

---

## One-Click Quick Start

### Prerequisites

- [Docker](https://docs.docker.com/get-docker/) & **Docker Compose v2** (`docker compose version`)
- *(Optional)* [Laravel CLI](https://laravel.com/rust/docs/installation#installing-the-laravel-cli) on host if you want the setup script to auto-scaffold a brand-new app into `./app`

### macOS & Linux

```bash
git clone https://github.com/your-username/laravel-rust-docker.git
cd laravel-rust-docker
chmod +x scripts/setup.sh
./scripts/setup.sh
```

### Windows (PowerShell)

```powershell
git clone https://github.com/your-username/laravel-rust-docker.git
cd laravel-rust-docker
.\scripts\setup.ps1
```

> **Already have a Laravel for Rust project?**
> Place it in `./app` or set `APP_PATH=/path/to/your/laravel-rust-app` in `.env`, then run `docker compose up -d --build`.

Once running:
- **Application**: `http://localhost:8000`
- **Health Check**: `http://localhost:8000/up`
- **Vite HMR (Dev)**: `http://localhost:5173`

---

## Services & Optional Profiles

### Core Services (Always Enabled)

| Service | Image / Target | Port (Dev) | Purpose |
| :--- | :--- | :--- | :--- |
| `app` | `docker/app/Dockerfile` | `8000`, `5173` | Laravel for Rust HTTP server (`Axum` + `Tokio`) & Vite HMR |
| `postgres` | `postgres:17-alpine` | `5432` | Primary PostgreSQL database + `laravel_testing` DB |
| `valkey` | `valkey/valkey:8-alpine` | `6379` | Redis-compatible store (`DB 0` queues, `DB 1` cache) |
| `migrate` | `docker/app/Dockerfile` | — | One-shot init container running `migrate --force` |
| `queue` | `docker/app/Dockerfile` | — | Background job worker (`queue:work`) |
| `scheduler` | `docker/app/Dockerfile` | — | Graceful 60s task scheduler (`schedule:run`) |

### Optional Profiles

Enable any combination of optional services using `--profile <name>`:

| Profile | Service(s) | Port | Command |
| :--- | :--- | :--- | :--- |
| `mysql` | `mysql:8.4` | `3306` | `docker compose --profile mysql up -d` |
| `reverb` | `reverb:start` | `8080` | `docker compose --profile reverb up -d` |
| `storage` | `minio` + `minio-init` | `9000`, `9001` | `docker compose --profile storage up -d` |
| `tracing` | `jaeger` (OTLP) | `16686`, `4318` | `docker compose --profile tracing up -d` |
| `tools` | `adminer` + `redis-commander` | `8081`, `8082` | `docker compose --profile tools up -d` |
| `proxy` | `caddy:2-alpine` | `80`, `443` | `docker compose --profile proxy up -d` |
| `benchmark` | `php-laravel` (PHP 8.4 FPM + Nginx + OPcache) | `8085` | `docker compose --profile benchmark up -d` |

Example enabling DB admin tools and Jaeger tracing:

```bash
docker compose --profile tools --profile tracing up -d
```

---

## Benchmarking & Stress Testing (Laravel for Rust vs. PHP/Laravel)

Created with **`laravel-rust-docker`**, this repository includes a complete side-by-side benchmarking & stress-testing suite so you can measure **Laravel for Rust** (`http://localhost:8000`) directly against a **PHP 8.4 / Laravel-equivalent baseline** (`http://localhost:8085`, FPM + Nginx + OPcache) sharing the exact same PostgreSQL 17 and Valkey 8 services.

### 1. Start the Benchmark Stack

```bash
docker compose --profile benchmark up -d
```

### 2. Interactive Browser Dashboard

Open **http://localhost:8000** to launch the built-in English benchmark UI, inspect all endpoints, and run live concurrent comparisons directly from your browser.

### 3. High-Concurrency CLI Stress Tests

Run the full 5-scenario stress test (Router Ping, JSON Serialization, CPU Fibonacci, PostgreSQL Query, Valkey/Redis Cache):

```powershell
# Windows (PowerShell)
.\scripts\benchmark.ps1 -Concurrency 50 -Duration 5
```

```bash
# Linux / macOS
./scripts/benchmark.sh 50 5
# or
make benchmark
```

Reports are automatically saved to `benchmark/results/latest.md` and `benchmark/results/latest.json`.

> **Tip:** In development (`compose.override.yaml`), Rust runs an unoptimized `dev` build. For maximum Rust throughput in benchmarks, test against the release build (`make up-prod` or `cargo run --release`).

---

## Queues & Task Scheduler

### Database vs. Redis/Valkey Queues

By default, Laravel for Rust uses `QUEUE_CONNECTION=database`. To switch to **Valkey (Redis)** queues:

1. Enable the `redis` feature in `app/Cargo.toml`:
   ```toml
   laravel-rust = { version = "0.1", features = ["database-postgres", "redis"] }
   ```
2. Update `.env`:
   ```ini
   QUEUE_CONNECTION=redis
   CACHE_STORE=redis
   SESSION_DRIVER=redis
   ```
   > **Note**: `REDIS_DB=0` (queues/default) and `REDIS_CACHE_DB=1` (cache) are pre-configured so flushing cache never deletes queued jobs.

### Scaling Queue Workers

Scale background workers horizontally at any time:

```bash
docker compose up -d --scale queue=4
```

### Graceful Shutdown

Both `app` and `queue` use `SERVER_SHUTDOWN_TIMEOUT=20` and `stop_grace_period: 30s` so in-flight HTTP requests and active background jobs finish cleanly on `SIGTERM`.

---

## Developer `Makefile` Commands

| Command | Description |
| :--- | :--- |
| `make setup` | Run one-click setup (`.env`, `APP_KEY`, scaffold, start stack) |
| `make up` / `make down` | Start or stop the development stack |
| `make logs` | Tail logs for `app`, `queue`, and `scheduler` |
| `make migrate` | Run database migrations (`migrate --force`) |
| `make fresh` | Wipe database and re-run migrations (dev only) |
| `make shell` | Open a `bash` shell inside the `app` container |
| `make test` | Run `cargo test` inside the container |
| `make check` | Run `cargo fmt --check`, `cargo clippy`, and `npm run check` |
| `make up-prod` | Build and start the hardened production stack with Caddy |
| `make clean` | Stop containers and remove all volumes (destructive) |

---

## Production Deployment

Use `compose.prod.yaml` with the `proxy` profile for production servers:

```bash
# 1. Configure production values in .env:
#    APP_ENV=production
#    APP_DEBUG=false
#    APP_DOMAIN=yourdomain.com
#    APP_URL=https://yourdomain.com

# 2. Build and start the hardened production stack
docker compose -f compose.yaml -f compose.prod.yaml --profile proxy up -d --build
```

For full hardening details (secrets management, TLS, Inertia SSR, memory limits, and Laravel Cloud migration), see [docs/PRODUCTION.md](docs/PRODUCTION.md) and [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

---

## Frequently Asked Questions

<details>
<summary><strong>How do I run Laravel for Rust with Docker Compose?</strong></summary>

Clone this repository and run `./scripts/setup.sh` (macOS/Linux) or `.\scripts\setup.ps1` (Windows PowerShell). The script generates your `APP_KEY`, sets up PostgreSQL 17 and Valkey 8, runs migrations, and starts the web server, queue worker, and scheduler.
</details>

<details>
<summary><strong>How do I switch from PostgreSQL to MySQL?</strong></summary>

Enable `database-mysql` instead of `database-postgres` in `app/Cargo.toml`, set `DB_CONNECTION=mysql` and `DATABASE_URL=mysql://laravel:secret@mysql:3306/laravel` in `.env`, and start the stack with `docker compose --profile mysql up -d`.
</details>

<details>
<summary><strong>Why are Rust builds fast inside Docker?</strong></summary>

In development (`compose.override.yaml`), Cargo's registry, git cache, and `target/` directory are persisted in named Docker volumes (`cargo_registry`, `cargo_git`, `cargo_target`). In production (`docker/app/Dockerfile`), `cargo-chef` caches compiled third-party crates as a separate Docker layer so source-only edits recompile quickly.
</details>

<details>
<summary><strong>How do I enable Inertia Server-Side Rendering (SSR) in Docker?</strong></summary>

Set `INERTIA_SSR=true` in `.env` before building the production image (`docker compose -f compose.yaml -f compose.prod.yaml build`). The `frontend-builder` stage automatically runs `npm run build:ssr` and copies `bootstrap/ssr/` into the runtime container.
</details>

---

## Documentation

- [Architecture Deep Dive](docs/ARCHITECTURE.md)
- [Production Hardening Guide](docs/PRODUCTION.md)
- [Contributing Guide](CONTRIBUTING.md)
- [Security Policy](SECURITY.md)
- [Changelog](CHANGELOG.md)
- [AI & LLM Index (`llms.txt`)](llms.txt)

## License

This project is open-sourced software licensed under the [MIT License](LICENSE).
