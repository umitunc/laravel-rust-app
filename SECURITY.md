# Security Policy

## Supported Versions

| Version | Supported |
| :--- | :--- |
| `1.x` | Yes |

## Reporting a Vulnerability

If you discover a security vulnerability in this Docker configuration, Dockerfile, or setup script:

1. **Do not** open a public GitHub issue.
2. Use GitHub's **Private Vulnerability Reporting** ("Security" tab -> "Report a vulnerability") or contact the repository maintainers directly.
3. Include a clear description of the issue, affected files, and steps to reproduce.

We aim to acknowledge reports within 48 hours and provide a fix or mitigation guidance promptly.

## Production Security Best Practices

- Always set `APP_ENV=production` and `APP_DEBUG=false` in production.
- Never commit `.env` files or `APP_KEY` secrets to source control.
- Rotate `APP_KEY`, database passwords, and MinIO/Reverb secrets before deploying.
- Use `compose.prod.yaml` with `--profile proxy` (Caddy) for automatic HTTPS and non-root container execution.
