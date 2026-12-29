#!/usr/bin/env bash
# Show a command, wait for Enter, run it, and keep its result on screen.
printf '\n  %s\n\n' "$*"
read -rp '  Enter runs it, Ctrl+C cancels. ' _
echo
"$@"
status=$?
if ((status == 0)); then
  printf '\n  done\n'
else
  printf '\n  failed (exit %s)\n' "$status"
fi
read -rp '  Enter closes this window. ' _
exit "$status"
