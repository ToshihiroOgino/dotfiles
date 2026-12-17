#!/bin/sh
for target in "$@"; do
	if [ -e "$target" ]; then
		/mnt/c/Windows/explorer.exe "$(wslpath -w "$target")"
	else
		/mnt/c/Windows/System32/rundll32.exe url.dll,FileProtocolHandler "$target"
	fi
done
exit 0
