#!/usr/bin/env bash
# Runtime verification for PD-Dashboard container
set -euo pipefail

ROOT="${PD_DASHBOARD_ROOT:-/app}"
MODE="${1:-data}"

check_file() {
    local path="$1"
    local label="$2"
    if [[ ! -e "${path}" ]]; then
        echo "[verify] MISSING: ${label} (${path})" >&2
        return 1
    fi
    echo "[verify] OK: ${label}"
}

verify_data() {
    local failed=0
    check_file "${ROOT}/pads_matched/by_tulip/README_mapping.csv" "TULIP mapping" || failed=1
    check_file "${ROOT}/labels_csv_files" "labels_csv_files dir" || failed=1
    check_file "${ROOT}/visual-consensus-dashboard/data/video_analysis.json" "video_analysis.json" || failed=1

    local tulip_count
    tulip_count="$(find "${ROOT}/pads_matched/by_tulip" -maxdepth 1 -type d -name 'TULIP_*' 2>/dev/null | wc -l)"
    if [[ "${tulip_count}" -lt 1 ]]; then
        echo "[verify] MISSING: at least one TULIP_* patient directory" >&2
        failed=1
    else
        echo "[verify] OK: ${tulip_count} TULIP patient directories"
    fi

    if [[ "${failed}" -ne 0 ]]; then
        echo "[verify] Data check FAILED. Mount pads_matched/ and labels_csv_files/ volumes." >&2
        exit 1
    fi
    echo "[verify] Data check passed."
}

verify_health() {
    local host="${DASH_HOST:-127.0.0.1}"
    local port="${DASH_PORT:-8050}"
    curl -fsS "http://${host}:${port}/" -o /dev/null
    echo "[verify] Health check passed (http://${host}:${port}/)."
}

case "${MODE}" in
    data)   verify_data ;;
    health) verify_health ;;
    *)
        echo "Usage: $0 {data|health}" >&2
        exit 1
        ;;
esac
