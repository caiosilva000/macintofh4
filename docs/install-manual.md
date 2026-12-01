# Manual installation

The launcher performs these steps automatically. Use this guide only if you prefer the terminal.

```sh
CX="/Applications/CrossOver.app/Contents/SharedSupport/CrossOver"
BOTTLE="$HOME/Library/Application Support/CrossOver/Bottles/Steam"
```

## 1. Quit CrossOver and the game

```sh
osascript -e 'quit app "CrossOver"'
```

## 2. Back up

```sh
for f in "$CX/lib/wine/x86_64-windows/kernelbase.dll" "$CX/lib/wine/x86_64-windows/d3d12.dll" \
         "$BOTTLE/drive_c/windows/system32/kernelbase.dll" "$BOTTLE/drive_c/windows/system32/d3d12.dll"; do
  [ -f "$f.bak_macintofh4" ] || cp -p "$f" "$f.bak_macintofh4"
done
cp -p "$BOTTLE/cxbottle.conf" "$BOTTLE/cxbottle.conf.bak_macintofh4"
```

## 3. Copy the patches

```sh
cp patches/kernelbase.dll "$CX/lib/wine/x86_64-windows/kernelbase.dll"
cp patches/kernelbase.dll "$BOTTLE/drive_c/windows/system32/kernelbase.dll"
cp patches/d3d12.dll "$CX/lib/wine/x86_64-windows/d3d12.dll"
cp patches/d3d12.dll "$BOTTLE/drive_c/windows/system32/d3d12.dll"
```

## 4. Configure the bottle

Add the compatibility variables under `[EnvironmentVariables]` in `$BOTTLE/cxbottle.conf`.

## 5. Rollback

```sh
for f in "$CX/lib/wine/x86_64-windows/kernelbase.dll" "$CX/lib/wine/x86_64-windows/d3d12.dll" \
         "$BOTTLE/drive_c/windows/system32/kernelbase.dll" "$BOTTLE/drive_c/windows/system32/d3d12.dll"; do
  [ -f "$f.bak_macintofh4" ] && mv "$f.bak_macintofh4" "$f"
done
mv "$BOTTLE/cxbottle.conf.bak_macintofh4" "$BOTTLE/cxbottle.conf"
```
