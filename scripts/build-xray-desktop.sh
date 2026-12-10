#!/usr/bin/env bash
# Сборка десктопных ядер xray (CLI-процесс) под Linux и Windows.
#
# В отличие от официального xray, наш main явно регистрирует tun-инбаунд
# (см. xray/cmd/desktop/main.go). Готовые бинари кладутся в dist/xray/<os>-<arch>/
# и подхватываются DesktopXrayEngine (см. resolveBinary).
#
# Использование:
#   scripts/build-xray-desktop.sh                 # все четыре цели
#   scripts/build-xray-desktop.sh linux/amd64     # только одна
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
XRAY_DIR="$ROOT/xray"
DIST_DIR="$ROOT/dist/xray"

export PATH="$HOME/go/bin:$PATH"

if ! command -v go >/dev/null 2>&1; then
    echo "go не найден. Установите Go 1.27+." >&2
    exit 1
fi

targets=("$@")
if [ ${#targets[@]} -eq 0 ]; then
    targets=(linux/amd64 linux/arm64 windows/amd64 windows/arm64)
fi

cd "$XRAY_DIR"

for target in "${targets[@]}"; do
    goos="${target%/*}"
    goarch="${target#*/}"
    platform="$goos-$goarch"
    out="$DIST_DIR/$platform"
    exe="xray"
    [ "$goos" = "windows" ] && exe="xray.exe"

    echo "==> $platform"
    mkdir -p "$out"
    CGO_ENABLED=0 GOOS="$goos" GOARCH="$goarch" \
        go build \
        -trimpath \
        -ldflags='-s -w -checklinkname=0' \
        -o "$out/$exe" \
        ./cmd/desktop
    echo "    $out/$exe"
done

echo "Готово. Бинари: $DIST_DIR"
