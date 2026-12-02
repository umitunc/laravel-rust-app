# Production Deployment Guide

## 1. Pre-Deployment Checklist

Before starting the production stack, verify these settings in `.env`:

```ini
APP_ENV=production
APP_DEBUG=false
APP_KEY=base64:<generated-production-key>
APP_DOMAIN=yourdomain.com
APP_URL=https://yourdomain.com

DB_PASSWORD=<strong-random-password>
SERVER_HOST=0.0.0.0
SERVER_PORT=8000
SERVER_SHUTDOWN_TIMEOUT=20
```

> **Warning:** Never deploy with `APP_DEBUG=true` or reuse a local development `APP_KEY`.

## 2. Launching Production Stack

```bash
docker compose -f compose.yaml -f compose.prod.yaml --profile proxy up -d --build
```

This command:
1. Builds the minimal `production` target (`debian:bookworm-slim`, non-root user).
2. Runs `migrate --force` before starting the web server and workers.
3. Starts **Caddy 2** on ports `80` and `443` with automatic Let's Encrypt HTTPS for `APP_DOMAIN`.

## 3. Scaling Queue Workers

```bash
docker compose -f compose.yaml -f compose.prod.yaml up -d --scale queue=4
```

## 4. Behind an External Load Balancer

If you terminate TLS at Cloudflare, AWS ALB, or Nginx instead of Caddy:
1. Omit `--profile proxy` and expose `app` on an internal port or private network.
2. Configure `middleware.trust_proxies([...])` in `app/src/app.rs` so `request.ip()` and HTTPS URL generation work accurately.

## 5. Persistent Storage

In multi-instance deployments, avoid storing user uploads on local container volumes. Configure `FILESYSTEM_DISK=s3` (or [Laravel Cloud Object Storage](https://laravel.com/rust/docs/filesystem)) in `.env`.
