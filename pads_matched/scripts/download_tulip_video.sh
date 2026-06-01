#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PADS_MATCHED_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
CONFIG_PATH="${PADS_MATCHED_DIR}/configs/tulip_ds.json"

if ! command -v python3 >/dev/null 2>&1; then
  echo "[ERROR] python3 not found."
  exit 1
fi

if ! python3 -c "import gdown" >/dev/null 2>&1; then
  echo "[ERROR] gdown Python package not found. Install first: pip install gdown"
  exit 1
fi

if ! command -v curl >/dev/null 2>&1; then
  echo "[ERROR] curl not found."
  exit 1
fi

if [[ ! -f "${CONFIG_PATH}" ]]; then
  echo "[ERROR] config not found: ${CONFIG_PATH}"
  exit 1
fi

# Resolve metadata.tulip_pads_matched_base_dir robustly.
# Expected config value example: "PD-Dashboard/pads_matched/by_tulip"
BASE_DIR_RAW="$(python3 - <<'PY' "${CONFIG_PATH}"
import json, sys
with open(sys.argv[1], "r", encoding="utf-8") as f:
    cfg = json.load(f)
print(cfg["metadata"]["tulip_pads_matched_base_dir"])
PY
)"

resolve_base_dir() {
  local raw="$1"
  if [[ "${raw}" = /* ]]; then
    echo "${raw}"
    return 0
  fi

  local c1="/workspace/${raw}"
  local c2="/workspace/source/${raw}"
  local c3="${PADS_MATCHED_DIR}/by_tulip"

  if [[ -d "${c1}" ]]; then
    echo "${c1}"
  elif [[ -d "${c2}" ]]; then
    echo "${c2}"
  else
    # Fallback to pads_matched/by_tulip (safe default in this repo)
    echo "${c3}"
  fi
}

BASE_DIR="$(resolve_base_dir "${BASE_DIR_RAW}")"
mkdir -p "${BASE_DIR}"
FORCE_DOWNLOAD="${FORCE_DOWNLOAD:-0}"
DOWNLOAD_SLEEP="${DOWNLOAD_SLEEP:-5}"

echo "[INFO] config: ${CONFIG_PATH}"
echo "[INFO] base_dir: ${BASE_DIR}"
echo "[INFO] force_download: ${FORCE_DOWNLOAD}"
echo "[INFO] download_sleep: ${DOWNLOAD_SLEEP}s (between tasks)"
echo "[INFO] method: gdown folder list + curl file download (gdown --folder often fails in containers)"

# Emit TSV rows: subject \t task \t url
python3 - <<'PY' "${CONFIG_PATH}" | while IFS=$'\t' read -r subject task url; do
import json, sys
with open(sys.argv[1], "r", encoding="utf-8") as f:
    cfg = json.load(f)
for subject, tasks in cfg["tulip_video_folder_link"].items():
    for task_name, folder_url in tasks.items():
        print(f"{subject}\t{task_name}\t{folder_url}")
PY
  target_dir="${BASE_DIR}/${subject}/videos/${task}"
  mkdir -p "${target_dir}"

  if [[ "${FORCE_DOWNLOAD}" != "1" ]]; then
    shopt -s nullglob
    existing_mp4=("${target_dir}"/Camera*.mp4)
    shopt -u nullglob
    if (( ${#existing_mp4[@]} >= 6 )); then
      echo "[SKIP] ${subject} / ${task} (already has ${#existing_mp4[@]} mp4 files)"
      continue
    fi
  fi

  echo "[DOWNLOAD] ${subject} / ${task}"
  echo "           -> ${target_dir}"
  if ! python3 - <<'PY' "${url}" "${target_dir}"; then
import subprocess
import sys
from pathlib import Path

from gdown.download_folder import download_folder

folder_url, target_dir = sys.argv[1], sys.argv[2]
Path(target_dir).mkdir(parents=True, exist_ok=True)

files = download_folder(
    folder_url,
    output=target_dir,
    quiet=False,
    skip_download=True,
)
if not files:
    raise SystemExit(1)

for item in files:
    out = Path(target_dir) / Path(item.path).name
    if out.is_file() and out.stat().st_size > 0:
        print(f"[SKIP] {out.name} (already exists)")
        continue

    print(f"[FILE] {item.path}")
    result = subprocess.run(
        [
            "curl",
            "-fL",
            "--retry",
            "3",
            "--retry-delay",
            "5",
            f"https://drive.google.com/uc?id={item.id}&export=download",
            "-o",
            str(out),
        ],
        check=False,
    )
    if result.returncode != 0:
        raise SystemExit(1)
PY
    echo "[WARN] download failed: ${subject} / ${task}"
    echo "       url=${url}"
    echo "       continue to next task..."
    continue
  fi

  sleep "${DOWNLOAD_SLEEP}"
done

echo "[DONE] All configured TULIP folders downloaded."
