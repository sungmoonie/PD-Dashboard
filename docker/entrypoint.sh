#!/usr/bin/env bash
# PD-Dashboard container entrypoint
set -euo pipefail

APP_DIR="/app/visual-consensus-dashboard"
export DASH_HOST="${DASH_HOST:-0.0.0.0}"
export DASH_PORT="${DASH_PORT:-8050}"
export DASH_DEBUG="${DASH_DEBUG:-false}"

run_python() {
    if command -v micromamba >/dev/null 2>&1; then
        exec micromamba run -n "${MAMBA_DEFAULT_ENV:-pd-dashboard}" "$@"
    fi
    exec "$@"
}

cmd="${1:-dashboard}"
shift || true

case "${cmd}" in
    dashboard)
        /app/docker/verify_runtime.sh data
        cd "${APP_DIR}"
        echo "[pd-dashboard] Starting Dash on ${DASH_HOST}:${DASH_PORT} (debug=${DASH_DEBUG})"
        run_python python app.py
        ;;
    ingest)
        cd /app
        echo "[pd-dashboard] Running DB ingestion pipeline..."
        run_python bash DB/scripts/run_all_ingest.sh
        ;;
    verify)
        /app/docker/verify_runtime.sh data
        /app/docker/verify_runtime.sh health
        ;;
    shell)
        cd /app
        exec bash
        ;;
    *)
        run_python "${cmd}" "$@"
        ;;
esac
