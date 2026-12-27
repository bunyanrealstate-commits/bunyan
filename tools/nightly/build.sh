#!/bin/bash
# bash build.sh <bunyan-new.json> <out-folder>  ->  يعمل ملف PDF بحسابات النهارده ويطبع مكانه
set -euo pipefail
H="$(cd "$(dirname "$0")" && pwd)"; IN="$(realpath "$1")"; mkdir -p "$2"; OUT="$(realpath "$2")"; D="${3:-$(TZ=Asia/Dubai date +%F)}"
python3 -c 'import playwright' 2>/dev/null || { pip install -q --break-system-packages playwright && python3 -m playwright install chromium; } >&2
node "$H/run.js" "$IN" "$D" > "$OUT/d.json"
F="$OUT/حسابات بنيان $D.pdf"; python3 "$H/make.py" "$OUT/d.json" "$F" >&2
[ "$(head -c4 "$F")" = "%PDF" ] && [ "$(stat -c%s "$F")" -gt 50000 ]
echo "$F"; sha256sum "$F" | cut -d' ' -f1
