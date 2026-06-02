#!/usr/bin/env bash
#
# TULIP_005 영상 재인코딩 스크립트
# Cloudflare R2에서 다운로드 → H.264 재인코딩 → 업로드용 output 생성
#
# 사용법:
#   bash reencode_tulip005.sh
#
# 완료 후 output/ 폴더의 파일을 Cloudflare R2에 덮어쓰기 업로드
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

R2_BASE="https://pub-5e7cb79a175143fd80bb9497eeaa4e41.r2.dev"
TULIP_ID="TULIP_005"

# R2 폴더명
FOLDERS=(
  "TULIP_005_17. Toe_tapping_left"
  "TULIP_005_18. Toe_tapping_right"
  "TULIP_005_26. Resting & hand tremor"
)

CAMERAS=(Camera1.mp4 Camera2.mp4 Camera3.mp4 Camera4.mp4 Camera5.mp4 Camera6.mp4)

# ffmpeg 설정
CRF="${CRF:-23}"
PRESET="${PRESET:-medium}"

WORK_DIR="${SCRIPT_DIR}/reencode_work"
OUTPUT_DIR="${SCRIPT_DIR}/output/${TULIP_ID}"

if ! command -v ffmpeg >/dev/null 2>&1; then
  echo "[ERROR] ffmpeg not found. Install: brew install ffmpeg"
  exit 1
fi

echo "============================================"
echo " TULIP_005 Video Re-encoding"
echo " mp4v → H.264 (AVC) + faststart"
echo " CRF=${CRF}, Preset=${PRESET}"
echo "============================================"
echo ""

total=0
success=0
skipped=0
failed=0

for folder in "${FOLDERS[@]}"; do
  folder_encoded="${folder// /%20}"
  folder_encoded="${folder_encoded//&/%26}"

  src_dir="${WORK_DIR}/${folder}"
  out_dir="${OUTPUT_DIR}/${folder}"
  mkdir -p "${src_dir}" "${out_dir}"

  echo "─── ${folder} ───"

  for cam in "${CAMERAS[@]}"; do
    total=$((total + 1))
    src="${src_dir}/${cam}"
    dst="${out_dir}/${cam}"

    # Skip if already encoded
    if [[ -f "${dst}" ]]; then
      echo "  [SKIP] ${cam} — already encoded"
      skipped=$((skipped + 1))
      continue
    fi

    # Download from R2 if not cached
    if [[ ! -f "${src}" ]]; then
      url="${R2_BASE}/${folder_encoded}/${cam}"
      echo -n "  [DOWN] ${cam} ... "
      if curl -fSL --retry 2 --progress-bar -o "${src}" "${url}"; then
        size=$(stat -f%z "${src}" 2>/dev/null || stat -c%s "${src}" 2>/dev/null)
        echo "$(echo "scale=1; ${size}/1048576" | bc)MB"
      else
        echo "FAILED (download)"
        rm -f "${src}"
        failed=$((failed + 1))
        continue
      fi
    fi

    # Re-encode to H.264
    echo -n "  [ENC]  ${cam} ... "
    if ffmpeg -y -i "${src}" \
        -c:v libx264 -preset "${PRESET}" -crf "${CRF}" \
        -c:a aac -b:a 128k \
        -movflags +faststart \
        -loglevel error \
        "${dst}" 2>&1; then
      src_size=$(stat -f%z "${src}" 2>/dev/null || stat -c%s "${src}" 2>/dev/null)
      dst_size=$(stat -f%z "${dst}" 2>/dev/null || stat -c%s "${dst}" 2>/dev/null)
      ratio=$(echo "scale=1; ${dst_size} * 100 / ${src_size}" | bc 2>/dev/null || echo "?")
      echo "OK (${ratio}% of original)"
      success=$((success + 1))
    else
      echo "FAILED (encode)"
      rm -f "${dst}"
      failed=$((failed + 1))
    fi
  done
  echo ""
done

# Clean up downloaded originals (optional)
echo "============================================"
echo " Results: ${success} encoded, ${skipped} skipped, ${failed} failed"
echo ""
echo " Output: ${OUTPUT_DIR}/"
echo ""
echo " 다음 단계: Cloudflare R2 대시보드에서 각 폴더를 업로드"
for folder in "${FOLDERS[@]}"; do
  echo "   ${folder}/ → Camera1~6.mp4"
done
echo ""
echo " 임시 다운로드 파일 정리:"
echo "   rm -rf ${WORK_DIR}"
echo "============================================"
