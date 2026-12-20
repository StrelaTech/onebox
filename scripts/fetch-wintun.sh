#!/usr/bin/env bash
# Скачивает Wintun 0.14.1 (подписанные DLL) в dist/wintun/.
# Нужен для Windows: Wintun.dll использует Go-ядро и отдельный xray.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="$ROOT/dist/wintun"
URL="https://pkgs.netbird.io/wintun/wintun-0.14.1.zip"
SHA256="07c256185d6ee3652e09fa55c0b673e2624b565e02c4b9091c79ca7d2f24ef51"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

curl -sSL --fail --max-time 120 -o "$TMP/wintun.zip" "$URL"
echo "$SHA256  $TMP/wintun.zip" | sha256sum -c -

PYTHON="${PYTHON:-}"
if [ -z "$PYTHON" ]; then
    for candidate in python3 python; do
        if command -v "$candidate" >/dev/null 2>&1 && "$candidate" -c 'import sys' >/dev/null 2>&1; then
            PYTHON="$candidate"
            break
        fi
    done
fi
if [ -z "$PYTHON" ]; then
    echo "Не найден Python 3 для распаковки архива" >&2
    exit 1
fi

mkdir -p "$DEST/amd64" "$DEST/arm64" "$DEST/x86"
"$PYTHON" - "$TMP/wintun.zip" "$DEST" <<'PY'
import os
import shutil
import sys
import zipfile

archive, dest = sys.argv[1:3]
mapping = {
    "wintun/bin/amd64/wintun.dll": "amd64/wintun.dll",
    "wintun/bin/arm64/wintun.dll": "arm64/wintun.dll",
    "wintun/bin/x86/wintun.dll": "x86/wintun.dll",
    "wintun/LICENSE.txt": "LICENSE.txt",
}
with zipfile.ZipFile(archive) as zf:
    names = set(zf.namelist())
    for member, rel in mapping.items():
        if member not in names:
            raise SystemExit(f"В архиве нет {member}")
        out_path = os.path.join(dest, rel)
        os.makedirs(os.path.dirname(out_path), exist_ok=True)
        with zf.open(member) as src, open(out_path, "wb") as dst:
            shutil.copyfileobj(src, dst)
PY

echo "Готово: $DEST"
