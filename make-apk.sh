#!/usr/bin/env bash
set -euo pipefail
DIST="${1:-}"
if [[ -z "$DIST" || ! -f "$DIST/index.html" ]]; then
  echo "Usage: ./make-apk.sh /path/to/vue/dist" >&2
  exit 1
fi
./copy-dist.sh "$DIST"
./build.sh
