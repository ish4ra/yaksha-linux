#!/bin/bash
cd "$(dirname "$0")" || exit 1
for d in "$@"; do ("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new --user-data-dir="$PWD/prof-$d" --no-first-run --allow-file-access-from-files --use-angle=swiftshader --enable-unsafe-swiftshader --hide-scrollbars --window-size=1920,1080 --force-device-scale-factor=${DPR:-1} --virtual-time-budget=8000 --screenshot="$PWD/$d.png" "file://$PWD/$d.html" >"$d.log" 2>&1 & p=$!; (sleep 45; kill $p 2>/dev/null) & w=$!; wait $p; kill $w 2>/dev/null) & done; wait; ls -l *.png
