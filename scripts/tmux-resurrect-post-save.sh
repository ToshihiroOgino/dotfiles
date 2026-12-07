#!/bin/sh
set -eu

file=$1
last=$(dirname "$file")/last
tmp=$file.tmp
tab=$(printf '\t')

tmux list-panes -a -F "#{session_name}$tab#{window_index}$tab#{pane_index}$tab#{@claude_session}" |
  awk '
    BEGIN { FS = OFS = "\t" }
    FILENAME == "-" { if ($4 != "") claude[$1, $2, $3] = $4; next }
    !second { if ($1 == "pane") panes[$2]++; next }
    ($1 == "pane" || $1 == "window") && panes[$2] == 1 { next }
    $1 == "pane" && $10 == "claude" && ($2, $3, $6) in claude { $11 = ":claude --resume " claude[$2, $3, $6] }
    { print }
  ' - "$file" second=1 "$file" >"$tmp"

count_panes() { grep -c '^pane' "$1" || true; }

if [ -e "$last" ]; then
  new_panes=$(count_panes "$tmp")
  start=$(tmux display-message -p '#{start_time}' || date +%s)
  uptime=$(( $(date +%s) - start ))
  if [ "$new_panes" -eq 0 ] ||
    { [ "$uptime" -lt 600 ] && [ "$new_panes" -lt "$(count_panes "$last")" ]; }; then
    cat "$last" >"$tmp"
  fi
fi
mv "$tmp" "$file"
