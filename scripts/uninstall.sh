#!/bin/bash
set -euo pipefail
CX="${CX:-/Applications/CrossOver.app/Contents/SharedSupport/CrossOver}"
BOTTLE="${1:-$HOME/Library/Application Support/CrossOver/Bottles/Steam}"

for d in "$CX/lib/wine/x86_64-windows" "$BOTTLE/drive_c/windows/system32"; do
  for f in kernelbase.dll d3d12.dll; do
    if [ -f "$d/$f.bak_macintofh4" ]; then
      mv -f "$d/$f.bak_macintofh4" "$d/$f"
      echo "restored $d/$f"
    fi
  done
done

CONF="$BOTTLE/cxbottle.conf"
if [ -f "$CONF.bak_macintofh4" ]; then
  mv -f "$CONF.bak_macintofh4" "$CONF"
  echo "restored $CONF"
fi
