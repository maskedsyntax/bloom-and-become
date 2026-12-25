#!/usr/bin/env bash
# Runs every test group, six at a time. Usage: bash tests/all.sh [path to lovec]
cd "$(dirname "$0")/.." || exit 1
export LOVE="${1:-/c/Program Files/LOVE/lovec.exe}"
export OUT; OUT=$(mktemp -d)
groups=(endure1 endure2 hearts regions pieces land life move story menus balance1 balance2 music_meadow music_wood music_marsh music_cliffs music_snow)
printf '%s\n' "${groups[@]}" | xargs -P 6 -I{} bash -c 'timeout 100 "$LOVE" . --test {} > "$OUT/{}" 2>&1 || touch "$OUT/failed"'
for g in "${groups[@]}"; do echo "== $g"; cat "$OUT/$g"; done
status=0; [ -e "$OUT/failed" ] && status=1
rm -r "$OUT"; exit $status
