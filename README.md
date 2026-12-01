<p align="center"><img src="docs/assets/hero.jpg" alt="Forza Horizon 4"></p>

# MacintoFH4

A macOS launcher and Wine patch set for **Forza Horizon 4** on Apple Silicon. It detects CrossOver,
checks your Steam library, installs the two patched DLLs into the engine and bottle, keeps backups,
and starts the game. There is no terminal work.

Built on an Apple M4 running macOS 27.2.1. The patches target the CrossOver 26.3 engine with
GPTK 4 (D3DMetal).

## What it does

- Finds CrossOver and selects its Wine engine.
- Finds bottles that contain Steam and Forza Horizon 4, including libraries on external drives.
- Installs `kernelbase.dll` and `d3d12.dll` into the engine and bottle, with SHA-256 checks,
  a per-bottle lock, and `*.bak_macintofh4` backups.
- Writes the environment variables the shim needs and removes them again on restore.
- Confirms Steam ownership through Steam OpenID, then runs `steam.exe -applaunch 1293830`.
- Restores the original files byte for byte and verifies each restore before deleting a backup.

## Requirements

- Apple Silicon Mac, macOS 13 or newer.
- A CrossOver 26.3 engine with GPTK 4 (D3DMetal), from
  [CrossOver](https://www.codeweavers.com/crossover).
- A Steam account that owns Forza Horizon 4 (app `1293830`), installed in a CrossOver bottle.
- `apd12.dll` (the GPTK 4 D3D12 provider) present in the bottle.

## Install the launcher

Download `MacintoFH4.app.zip` from [Releases](../../releases), unzip it, and move the app to
`/Applications`. The build is ad-hoc signed, so the first launch needs right-click → **Open**.

```sh
./launcher/build.sh
open build/MacintoFH4.app
```

## First run

1. **Engine** — install CrossOver 26.3, then reopen the launcher.
2. **Bottle** — pick the bottle that contains Steam and Forza Horizon 4.
3. **Patches** — press Install. The launcher backs up four files, checks patch checksums, copies
   them into the engine and bottle, and writes the environment.
4. **Steam** — sign in through Steam in your browser.

## What gets patched

| File | Installed to | Why |
|---|---|---|
| `kernelbase.dll` | Engine `lib/wine/x86_64-windows` and bottle `system32` | Answers the UWP/VCLibs package query the game blocks on at startup. |
| `d3d12.dll` | Engine `lib/wine/x86_64-windows` and bottle `system32` | D3D12 proxy shim for compatibility fixes. |

## Restore and uninstall

Press **Restore originals** on the Patches screen, or restore the `*.bak_macintofh4` backups by
hand. The launcher restores each file, compares it with the backup hash, and removes the backup only
after verification.

Command line fallback: [`scripts/install.sh`](scripts/install.sh) and
[`scripts/uninstall.sh`](scripts/uninstall.sh). Manual steps:
[`docs/install-manual.md`](docs/install-manual.md).

## Troubleshooting

- **No bottles are listed:** install CrossOver or use **Choose bottle** in Setup.
- **Black screen or a D3D12 error:** confirm `apd12.dll` exists in the bottle and Setup uses
  D3DMetal.
- **The game is not found:** check external drive mounts and bottle drive mappings.

## Security and privacy

- Sign-in uses Steam OpenID; the launcher never sees your Steam password or stores a token.
- The optional Steam Web API key stays in memory only.
- No telemetry or analytics.
- Patches are copied locally; the launcher does not download DLLs at runtime.

## Build and test

```sh
./launcher/build.sh
./launcher/tests/run.sh
```

## License

MIT. See [LICENSE](LICENSE).
