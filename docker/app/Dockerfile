# syntax=docker/dockerfile:1.7

# ==============================================================================
# Laravel for Rust - Multi-Stage Dockerfile
# Supports:
#   - `dev`:        Hot-reload development with Rust, Node.js, Vite Plus, & Laravel CLI
#   - `production`: Minimal Debian slim image with compiled binary & built assets
# ==============================================================================

ARG RUST_VERSION=1.99
ARG NODE_VERSION=22

# ------------------------------------------------------------------------------
# Stage 1: Base Rust toolchain + cargo-chef
# ------------------------------------------------------------------------------
FROM rust:${RUST_VERSION}-bookworm AS base

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    git \
    pkg-config \
    libssl-dev \
    && rm -rf /var/lib/apt/lists/*

RUN cargo install cargo-chef --locked

WORKDIR /app

# ------------------------------------------------------------------------------
# Stage 2: Development environment (Rust + Node.js + Laravel CLI + cargo-watch)
# ------------------------------------------------------------------------------
FROM base AS dev

ARG NODE_VERSION

RUN curl -fsSL "https://deb.nodesource.com/setup_${NODE_VERSION}.x" | bash - \
    && apt-get install -y --no-install-recommends nodejs \
    && rm -rf /var/lib/apt/lists/*

# Install Laravel CLI for `laravel dev`, `laravel migrate`, `laravel queue:work`, etc.
RUN curl -fsSL https://laravel.com/install.sh | sh \
    && ln -sf /root/.laravel/bin/laravel /usr/local/bin/laravel

# Optional fast file watcher for Rust hot-reloading inside containers
RUN cargo install cargo-watch --locked

# Copy container lifecycle scripts
COPY docker/app/entrypoint.sh /usr/local/bin/entrypoint.sh
COPY docker/app/scheduler.sh /usr/local/bin/scheduler.sh
RUN chmod +x /usr/local/bin/entrypoint.sh /usr/local/bin/scheduler.sh

ENV SERVER_HOST=0.0.0.0 \
    SERVER_PORT=8000 \
    CARGO_INCREMENTAL=1

EXPOSE 8000 5173 8080

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["cargo", "run"]

# ------------------------------------------------------------------------------
# Stage 3: Planner (computes dependency recipe for cargo-chef caching)
# ------------------------------------------------------------------------------
FROM base AS planner

COPY app/ .
RUN cargo chef prepare --recipe-path recipe.json

# ------------------------------------------------------------------------------
# Stage 4: Dependency Builder (cached unless Cargo.toml / Cargo.lock changes)
# ------------------------------------------------------------------------------
FROM base AS cacher

COPY --from=planner /app/recipe.json recipe.json
RUN cargo chef cook --release --recipe-path recipe.json

# ------------------------------------------------------------------------------
# Stage 5: Frontend Asset Builder (Vite Plus / Inertia / Tailwind)
# ------------------------------------------------------------------------------
FROM node:${NODE_VERSION}-bookworm-slim AS frontend-builder

ARG BUILD_SSR=false

WORKDIR /app

COPY app/package*.json ./
RUN npm ci --no-audit --no-fund

COPY app/ .
RUN if [ "$BUILD_SSR" = "true" ]; then \
        npm run build:ssr; \
    else \
        npm run build; \
    fi

# ------------------------------------------------------------------------------
# Stage 6: Release Binary Builder
# ------------------------------------------------------------------------------
FROM base AS builder

COPY --from=cacher /app/target target
COPY --from=cacher /usr/local/cargo /usr/local/cargo
COPY app/ .

# Build single release binary (migrations are embedded by Laravel for Rust)
RUN cargo build --release --locked \
    && find target/release -maxdepth 1 -type f -executable ! -name "*.so" ! -name "*.d" \
       -exec cp {} /usr/local/bin/laravel-app \;

# ------------------------------------------------------------------------------
# Stage 7: Minimal Production Runtime
# ------------------------------------------------------------------------------
FROM debian:bookworm-slim AS production

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    libssl3 \
    tini \
    && rm -rf /var/lib/apt/lists/*

# Create non-root user
RUN groupadd --gid 1000 laravel \
    && useradd --uid 1000 --gid laravel --shell /bin/bash --create-home laravel

WORKDIR /app

# Copy compiled binary and runtime directories required by Laravel for Rust
COPY --from=builder /usr/local/bin/laravel-app /usr/local/bin/laravel-app
COPY --from=frontend-builder /app/public ./public
COPY --from=builder /app/resources/views ./resources/views

# Ensure writable storage & bootstrap directories exist
RUN mkdir -p storage/app/private storage/app/public storage/logs bootstrap/ssr \
    && chown -R laravel:laravel /app

# Optional SSR bundle copy (only if built)
COPY --from=frontend-builder /app/bootstrap/ ./bootstrap/

# Copy lifecycle scripts
COPY docker/app/entrypoint.sh /usr/local/bin/entrypoint.sh
COPY docker/app/scheduler.sh /usr/local/bin/scheduler.sh
RUN chmod +x /usr/local/bin/entrypoint.sh /usr/local/bin/scheduler.sh

ENV APP_ENV=production \
    APP_DEBUG=false \
    SERVER_HOST=0.0.0.0 \
    SERVER_PORT=8000 \
    SERVER_SHUTDOWN_TIMEOUT=20

USER laravel

EXPOSE 8000 8080

HEALTHCHECK --interval=15s --timeout=5s --start-period=15s --retries=3 \
    CMD curl -fsS http://127.0.0.1:${SERVER_PORT:-8000}/up || exit 1

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/entrypoint.sh"]
CMD ["/usr/local/bin/laravel-app"]
