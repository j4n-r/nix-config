#!/usr/bin/env bash
# Collects diagnostics after Amp desktop shows a blank window (renderer crash).
# Usage: amp-desktop-diag.sh [since]   e.g. amp-desktop-diag.sh "-2h" (default)
# Writes a report to ~/tmp/amp-desktop-diag-<timestamp>/ and prints a summary.
set -u
since="${1:--2h}"
out="$HOME/tmp/amp-desktop-diag-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$out"

ps -eo pid,ppid,etime,rss,args | grep '[a]mp-desktop' | cut -c1-300 >"$out/processes.txt"
journalctl --user --since "$since" --no-pager | grep -iE 'amp-desktop|amp\\x2ddesktop' >"$out/journal-user.txt"
journalctl -k --since "$since" --no-pager | grep -iE 'oom|killed process|segfault|gpu|drm|amdgpu|i915' >"$out/journal-kernel.txt"
coredumpctl list --no-pager --since "$since" 2>/dev/null | grep -E 'TIME|amp-desktop' >"$out/coredumps.txt"
for pid in $(coredumpctl list --no-pager --since "$since" 2>/dev/null | awk '/amp-desktop/ {print $5}'); do
  coredumpctl info "$pid" --no-pager >"$out/coredump-$pid.txt" 2>&1
done
cp -r "$HOME/.config/amp-desktop/logs" "$out/app-logs" 2>/dev/null
find "$HOME/.config/amp-desktop/Crashpad" -type f -newermt "${since#-} ago" 2>/dev/null >"$out/crashpad-files.txt"
{ free -h; echo; uname -a; echo; readlink -f "$(command -v amp-desktop)"; } >"$out/system.txt"

renderers=$(grep -c -- '--type=renderer' "$out/processes.txt")
echo "Report: $out"
echo "Renderer processes alive: $renderers"
echo "Renderer crashes since $since:"
grep -h -E 'Timestamp|Signal|--type=' "$out"/coredump-*.txt 2>/dev/null |
  sed -E 's/Command Line: .*--type=([a-z-]+).*/Process type: \1/'
echo "'Render frame was disposed' errors: $(grep -c 'Render frame was disposed' "$out/journal-user.txt")"
echo "Kernel OOM kills: $(grep -ciE 'oom|killed process' "$out/journal-kernel.txt")"
