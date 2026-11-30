<p align="center"><img src="docs/images/launcher.png" alt="MacintoFH4 launcher" width="720"></p>

# MacintoFH4

A macOS launcher for **Forza Horizon 4** on Apple Silicon. It verifies Steam ownership,
installs the Wine patches, and starts the game — no terminal work.

## How it works

1. **Sign in with Steam** — Steam OpenID login in your browser, then an ownership check for
   Forza Horizon 4 (app `1293830`).
2. **Install patches** — copies the two patched DLLs into CrossOver and your bottle, and writes
   the required environment variables. Originals are backed up as `*.bak_macintofh4`.
3. **Play** — starts Steam inside the bottle and launches the game with the patched environment.

## Requirements

- Apple Silicon Mac, macOS 13 or newer (macOS 26/27 for GPTK 4).
- [CrossOver 26.3](https://www.codeweavers.com/crossover/download) with GPTK 4 (D3DMetal).
- A Steam account that owns Forza Horizon 4, with the game installed in a CrossOver bottle.

## Install the launcher

Download `MacintoFH4.app.zip` from [Releases](../../releases), unzip, and move the app to
`/Applications`. The build is ad-hoc signed, so on first launch use right-click → **Open**.

Or build it yourself (Xcode command line tools required):

```sh
./launcher/build.sh
open build/MacintoFH4.app
```

## Ownership check

The launcher reads your public Steam game list. If your profile hides game details you can paste
a free [Steam Web API key](https://steamcommunity.com/dev/apikey) into the optional field — it is
kept in memory for the session only.

## What gets patched

| File | Installed to | Why |
|---|---|---|
| `kernelbase.dll` | CrossOver engine + bottle `system32` | Answers the UWP/VCLibs package query the game blocks on at startup. |
| `d3d12.dll` | CrossOver engine + bottle `system32` | D3D12 proxy shim: input-stride fix, aligned-heap repair, and exception bypasses for world entry and drift zones. |

The shim forwards to the real D3DMetal provider (`apd12.dll`) and is controlled by:

```ini
"CX_GRAPHICS_BACKEND" = "d3dmetal"
"HB_D3D12_REAL" = "apd12.dll"
"HB_TSSHIM_EXPLICIT_INPUT_OFFSETS" = "1"
"HB_TSSHIM_FIX_WORLD_ENTRY" = "1"
"HB_TSSHIM_FIX_ALIGNED_HEAP" = "1"
"HB_TSSHIM_FIX_DRIFT_ZONE" = "1"
```

## Uninstall

Press **Uninstall** in the launcher, or restore the `*.bak_macintofh4` backups by hand.
Command line fallback: [`scripts/install.sh`](scripts/install.sh) and [`scripts/uninstall.sh`](scripts/uninstall.sh).
Manual steps: [`docs/install-manual.md`](docs/install-manual.md).

## Notes

- No game files are modified and no game content is distributed.
- Online sessions are unstable; some textures still render incorrectly.

## License

MIT. Forza Horizon 4 is a trademark of Microsoft / Playground Games. This project is not
affiliated with Microsoft, Playground Games, Valve, or CodeWeavers.
