#!/bin/sh
set -eu

file=$1
last=$(dirname "$file")/last
pruned=$file.pruned

awk -F '\t' '
  NR == FNR { if ($1 == "pane") panes[$2]++; next }
  ($1 == "pane" || $1 == "window") && panes[$2] == 1 { next }
  { print }
' "$file" "$file" >"$pruned"

if ! grep -q '^pane' "$pruned" && [ -e "$last" ]; then
  cat "$last" >"$pruned"
fi
mv "$pruned" "$file"
