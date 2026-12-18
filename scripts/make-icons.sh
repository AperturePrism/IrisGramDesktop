#!/usr/bin/env bash
# 用 IrisGram 标志生成全部应用图标资源。
#
#   ./scripts/make-icons.sh /path/to/logo.png
#
# 生成：
#   - Telegram/Telegram/Images.xcassets/Icon.iconset/   （非 Xcode 构建）
#   - Telegram/Telegram/AppIcon-*.icon/                  （Xcode 构建，SVG 内嵌 PNG）
#   - Telegram/Resources/art/icon*.png                   （Linux / 桌面）
set -euo pipefail

SRC="${1:-}"
if [[ -z "$SRC" || ! -f "$SRC" ]]; then
  echo "usage: $0 <logo.png>" >&2
  exit 2
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ICONSET="$ROOT/Telegram/Telegram/Images.xcassets/Icon.iconset"
ART="$ROOT/Telegram/Resources/art"

echo "source: $SRC"

# --- macOS iconset (icon_16x16.png .. icon_512x512@2x.png) --------------------
for base in 16 32 128 256 512; do
  sips -z "$base" "$base" "$SRC" --out "$ICONSET/icon_${base}x${base}.png" >/dev/null
  sips -z "$((base * 2))" "$((base * 2))" "$SRC" --out "$ICONSET/icon_${base}x${base}@2x.png" >/dev/null
done

# --- Linux / desktop icons ---------------------------------------------------
for base in 16 32 48 64 128 256 512; do
  sips -z "$base" "$base" "$SRC" --out "$ART/icon${base}.png" >/dev/null
  sips -z "$((base * 2))" "$((base * 2))" "$SRC" --out "$ART/icon${base}@2x.png" >/dev/null
done

# --- Windows .ico (multi-size, PNG payloads) ----------------------------------
python3 - "$SRC" "$ART/icon256.ico" <<'PY'
import struct, subprocess, sys, tempfile
from pathlib import Path

src, out = sys.argv[1], sys.argv[2]
sizes = [16, 24, 32, 48, 64, 128, 256]

payloads = []
for px in sizes:
    with tempfile.NamedTemporaryFile(suffix=".png", delete=False) as tmp:
        path = tmp.name
    subprocess.run(["sips", "-z", str(px), str(px), src, "--out", path],
                   check=True, capture_output=True)
    payloads.append((px, Path(path).read_bytes()))
    Path(path).unlink()

header = struct.pack("<HHH", 0, 1, len(payloads))
offset = 6 + 16 * len(payloads)
entries, blobs = b"", b""
for px, data in payloads:
    entries += struct.pack("<BBBBHHII", px % 256, px % 256, 0, 0, 1, 32, len(data), offset)
    blobs += data
    offset += len(data)

Path(out).write_bytes(header + entries + blobs)
print(f"  wrote {out} ({len(payloads)} sizes)")
PY

# --- Xcode .icon bundles ------------------------------------------------------
# iconcomposer accepts a raster image embedded in the SVG, so the new logo can
# replace the vector artwork without needing an SVG trace.
EMBED_DIR="$(mktemp -d)"
trap 'rm -rf "$EMBED_DIR"' EXIT
EMBED_PNG="$EMBED_DIR/logo.png"
cp "$SRC" "$EMBED_PNG"
EMBED_BASE64="$(base64 -i "$EMBED_PNG" | tr -d '\n')"

for dir in "$ROOT"/Telegram/Telegram/AppIcon-*.icon; do
  svg="$dir/Assets/app.svg"
  [[ -f "$svg" ]] || continue
  cat > "$svg" <<SVG
<svg width="1200" height="1200" viewBox="0 0 1200 1200" fill="none" xmlns="http://www.w3.org/2000/svg">
<defs>
<clipPath id="irisgram-clip"><rect width="1200" height="1200" rx="600"/></clipPath>
</defs>
<g clip-path="url(#irisgram-clip)">
<image width="1200" height="1200" preserveAspectRatio="xMidYMid meet" href="data:image/png;base64,${EMBED_BASE64}"/>
</g>
</svg>
SVG
  echo "  updated $(basename "$dir")"
done

# --- in-app app icons and logos ----------------------------------------------
for dir in "$ROOT"/Telegram/Resources/art/ayu/*/; do
  name="$(basename "$dir")"
  sips -z 256 256 "$SRC" --out "$dir/app.png" >/dev/null
  cp "$ART/icon256.ico" "$dir/app_icon.ico"
  echo "  updated art/ayu/$name"
done

for icon in Chibi Chibi2 Win95; do
  sips -z 256 256 "$SRC" --out "$ROOT/Telegram/Telegram/AppIcon-${icon}.icon/Assets/app.png" >/dev/null
done

sips -z 256 256 "$SRC" --out "$ART/logo_256.png" >/dev/null
sips -z 256 256 "$SRC" --out "$ART/logo_256_no_margin.png" >/dev/null
sips -z 1024 1024 "$SRC" --out "$ART/icon_round512@2x.png" >/dev/null

echo "done"
