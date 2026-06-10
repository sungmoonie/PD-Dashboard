# PD-Dashboard — reproducible environment & Docker commands
#   make help

SHELL := /bin/bash
.PHONY: help build up down logs restart shell verify ingest lock conda-env pip-env clean

COMPOSE := docker compose
IMAGE   := pd-dashboard:1.0.0

help:
	@echo "PD-Dashboard — Docker build & run"
	@echo "  Quick start:  make build && make up && make verify"
	@echo "  Docs:         README.md (section 3A), docs/RUNBOOK.md"
	@echo ""
	@echo "Commands:"
	@echo "  make build       Build Docker image ($(IMAGE))"
	@echo "  make up          Start dashboard (http://localhost:8050)"
	@echo "  make down        Stop containers"
	@echo "  make logs        Tail dashboard logs"
	@echo "  make restart     Restart dashboard"
	@echo "  make shell       Open shell in running container"
	@echo "  make verify      Check data mounts + HTTP health"
	@echo "  make ingest      Run DB ingestion (optional profile)"
	@echo "  make lock        Regenerate requirements.lock.txt from conda dashboard env"
	@echo "  make conda-env   Create local conda env from environment.yml"
	@echo "  make pip-env     Create local venv from requirements.txt"
	@echo "  make clean       Remove containers and image"

build:
	$(COMPOSE) build

up: build
	$(COMPOSE) up -d
	@echo "Dashboard: http://localhost:$${DASH_PORT:-8050}"

down:
	$(COMPOSE) down

logs:
	$(COMPOSE) logs -f dashboard

restart:
	$(COMPOSE) restart dashboard

shell:
	$(COMPOSE) exec dashboard bash

verify:
	$(COMPOSE) exec dashboard /app/docker/verify_runtime.sh data
	$(COMPOSE) exec dashboard /app/docker/verify_runtime.sh health

ingest: build
	$(COMPOSE) --profile ingest run --rm ingest

lock:
	@echo "Exporting dashboard conda env pip freeze..."
	@conda run -n dashboard pip freeze > requirements.lock.txt
	@echo "Updated requirements.lock.txt"

conda-env:
	conda env create -f environment.yml --force
	@echo "Activate: conda activate pd-dashboard"

pip-env:
	python3 -m venv .venv
	.venv/bin/pip install -U pip
	.venv/bin/pip install -r requirements.txt
	@echo "Activate: source .venv/bin/activate"

clean:
	$(COMPOSE) down --rmi local -v
