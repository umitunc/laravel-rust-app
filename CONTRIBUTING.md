# Contributing to `laravel-rust-docker`

Thank you for considering contributing to **laravel-rust-docker**! We welcome improvements to Dockerfiles, Compose profiles, setup scripts, CI checks, and documentation.

## Ways to Contribute

- **Bug Reports**: Open an issue with reproduction steps, OS, Docker version, and container logs.
- **Feature Requests**: Propose new optional Compose profiles, database engines, or developer ergonomics improvements.
- **Pull Requests**: Fix bugs, optimize image sizes, or improve documentation.

## Development Workflow

1. Fork the repository and create a branch from `main`:
   ```bash
   git checkout -b feat/your-feature-name
   ```
2. Test your changes locally against all affected Compose configurations:
   ```bash
   docker compose config -q
   docker compose -f compose.yaml -f compose.prod.yaml config -q
   ```
3. Lint shell scripts (`shellcheck`) and Dockerfiles (`hadolint`) if available.
4. Keep `README.md`, `.env.example`, and `llms.txt` in sync when adding new environment variables or profiles.
5. Open a Pull Request using the PR template.

## Code of Conduct

Please note that this project is released with a [Contributor Code of Conduct](CODE_OF_CONDUCT.md). By participating, you agree to abide by its terms.
