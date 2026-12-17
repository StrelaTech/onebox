#!/usr/bin/env bash
# Скачивает Wintun 0.14.1 (подписанные DLL) в dist/wintun/.
# Нужен для Windows: Wintun.dll использует Go-ядро (onebox-core) и xray-core.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="$ROOT/dist/wintun"
URL="https://pkgs.netbird.io/wintun/wintun-0.14.1.zip"
SHA256="07c256185d6ee3652e09fa55c0b673e2624b565e02c4b9091c79ca7d2f24ef51"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

curl -sSL --fail --max-time 120 -o "$TMP/wintun.zip" "$URL"
echo "$SHA256  $TMP/wintun.zip" | sha256sum -c -

mkdir -p "$DEST/amd64" "$DEST/arm64" "$DEST/x86"
unzip -j -o "$TMP/wintun.zip" 'wintun/bin/amd64/wintun.dll' -d "$DEST/amd64" >/dev/null
unzip -j -o "$TMP/wintun.zip" 'wintun/bin/arm64/wintun.dll' -d "$DEST/arm64" >/dev/null
unzip -j -o "$TMP/wintun.zip" 'wintun/bin/x86/wintun.dll' -d "$DEST/x86" >/dev/null
unzip -j -o "$TMP/wintun.zip" 'wintun/LICENSE.txt' -d "$DEST" >/dev/null

echo "Готово: $DEST"
