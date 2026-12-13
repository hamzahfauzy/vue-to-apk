#!/usr/bin/env bash
set -euo pipefail
DIST="${1:-}"
if [[ -z "$DIST" || ! -f "$DIST/index.html" ]]; then
  echo "Usage: ./copy-dist.sh /path/to/dist" >&2
  exit 1
fi
rm -rf app/src/main/assets/www
mkdir -p app/src/main/assets/www
cp -a "$DIST"/. app/src/main/assets/www/
echo "Dist berhasil disalin."
