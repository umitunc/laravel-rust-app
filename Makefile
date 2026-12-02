.PHONY: help setup up down restart build logs ps shell migrate fresh queue schedule test check benchmark benchmark-up benchmark-down up-prod build-prod down-prod clean

COMPOSE_PROD := docker compose -f compose.yaml -f compose.prod.yaml

help: ## Show available commands
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

setup: ## One-click setup (.env, APP_KEY, app scaffold, and stack start)
	@./scripts/setup.sh

up: ## Start development stack in background
	docker compose up -d

down: ## Stop all containers
	docker compose down

restart: ## Restart all services
	docker compose restart

build: ## Rebuild containers
	docker compose build

logs: ## Follow logs for app, queue, and scheduler
	docker compose logs -f app queue scheduler

ps: ## List running containers and health status
	docker compose ps

shell: ## Open an interactive bash shell inside the app container
	docker compose exec app bash

migrate: ## Run database migrations
	docker compose run --rm migrate

fresh: ## Wipe database and re-run all migrations (DEV ONLY)
	docker compose exec app cargo run -- migrate:fresh --force

queue: ## Tail queue worker logs
	docker compose logs -f queue

schedule: ## Run scheduled tasks manually once
	docker compose exec app cargo run -- schedule:run

test: ## Run Rust test suite (`cargo test`)
	docker compose exec app cargo test

check: ## Run Rust fmt, clippy, and frontend checks
	docker compose exec app bash -c "cargo fmt --check && cargo clippy --all-targets && npm run check"

benchmark-up: ## Start stack with PHP 8.4/Laravel baseline for side-by-side benchmarking
	docker compose --profile benchmark up -d

benchmark-down: ## Stop benchmark profile containers
	docker compose --profile benchmark down

benchmark: ## Run Laravel for Rust vs. PHP/Laravel stress tests (50 workers, 5s each)
	@./scripts/benchmark.sh 50 5

build-prod: ## Build production images
	$(COMPOSE_PROD) build

up-prod: ## Start production stack with Caddy reverse proxy
	$(COMPOSE_PROD) --profile proxy up -d --build

down-prod: ## Stop production stack
	$(COMPOSE_PROD) --profile proxy down

clean: ## Remove containers, networks, and build volumes (destructive)
	docker compose down -v --remove-orphans
