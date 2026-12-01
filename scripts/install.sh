#!/bin/bash
# Command line installer (the launcher app is the supported path).
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
PATCHES="$(cd "$HERE/../patches" && pwd)"
CX="${CX:-/Applications/CrossOver.app/Contents/SharedSupport/CrossOver}"
BOTTLE="${1:-$HOME/Library/Application Support/CrossOver/Bottles/Steam}"
ENGINE_WIN="$CX/lib/wine/x86_64-windows"
BOTTLE_WIN="$BOTTLE/drive_c/windows/system32"

for d in "$ENGINE_WIN" "$BOTTLE_WIN"; do
  [ -d "$d" ] || { echo "missing directory: $d" >&2; exit 1; }
done

for f in kernelbase.dll d3d12.dll; do
  for d in "$ENGINE_WIN" "$BOTTLE_WIN"; do
    [ -f "$d/$f.bak_macintofh4" ] || cp -p "$d/$f" "$d/$f.bak_macintofh4"
    cp "$PATCHES/$f" "$d/$f"
    echo "installed $d/$f"
  done
done

CONF="$BOTTLE/cxbottle.conf"
if [ -f "$CONF" ]; then
  [ -f "$CONF.bak_macintofh4" ] || cp -p "$CONF" "$CONF.bak_macintofh4"
  python3 - "$CONF" <<'PY'
import sys
conf = sys.argv[1]
env = {
    "CX_GRAPHICS_BACKEND": "d3dmetal",
    "HB_D3D12_REAL": "apd12.dll",
    "HB_TSSHIM_EXPLICIT_INPUT_OFFSETS": "1",
    "HB_TSSHIM_FIX_WORLD_ENTRY": "1",
    "HB_TSSHIM_FIX_ALIGNED_HEAP": "1",
    "HB_TSSHIM_FIX_DRIFT_ZONE": "1",
}
lines = open(conf, encoding="utf-8").read().split("\n")
try:
    start = next(i for i, l in enumerate(lines) if l.strip() == "[EnvironmentVariables]")
except StopIteration:
    print("no [EnvironmentVariables] section; set the variables in CrossOver by hand")
    sys.exit(0)
end = len(lines)
for i in range(start + 1, len(lines)):
    if lines[i].strip().startswith("["):
        end = i
        break
for key, value in sorted(env.items()):
    entry = '"{}" = "{}"'.format(key, value)
    hit = None
    for i in range(start + 1, end):
        if lines[i].strip().startswith('"' + key + '"'):
            hit = i
            break
    if hit is None:
        lines.insert(end, entry)
        end += 1
    else:
        lines[hit] = entry
open(conf, "w", encoding="utf-8").write("\n".join(lines))
print("wrote environment variables to " + conf)
PY
fi

echo "done. Start Steam in the bottle, then launch the game."
