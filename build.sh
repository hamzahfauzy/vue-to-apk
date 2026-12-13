#!/usr/bin/env bash
set -euo pipefail
if [[ ! -f app/src/main/assets/www/index.html ]]; then
  echo "[ERROR] Folder dist belum disalin. Jalankan: ./build.sh /path/ke/dist" >&2
  exit 1
fi
gradle --no-daemon assembleDebug
echo "APK: app/build/outputs/apk/debug/app-debug.apk"
