# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-02

### Added
- Multi-stage `docker/app/Dockerfile` with `dev` (Rust, Node.js, Vite Plus, Laravel CLI, `cargo-watch`), `cargo-chef` dependency caching, and minimal non-root `production` stage.
- Core `compose.yaml` with PostgreSQL 17, Valkey 8 (Redis-compatible), one-shot `migrate` container, `app` server (`/up` healthcheck), scalable `queue` worker, and signal-aware `scheduler` (`schedule:run`).
- Local development `compose.override.yaml` with persistent Cargo/Node volumes for fast rebuilds.
- Hardened `compose.prod.yaml` overlay with non-root execution, `no-new-privileges`, memory limits, and Caddy 2 reverse proxy.
- Optional Compose profiles: `mysql`, `reverb`, `storage` (MinIO), `tracing` (Jaeger), `tools` (Adminer + Redis Commander), and `proxy` (Caddy).
- One-click setup scripts for macOS/Linux (`scripts/setup.sh`) and Windows (`scripts/setup.ps1`), plus `Makefile` shortcuts.
- Full English documentation (`README.md`, `docs/ARCHITECTURE.md`, `docs/PRODUCTION.md`, `docs/SEO_GEO_METADATA.md`), `llms.txt`, MIT `LICENSE`, and GitHub Actions CI.
