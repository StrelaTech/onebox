#!/usr/bin/env bash
# Установщик OneBox для Linux (любой дистрибутив).
# Работает без root: ставит в ~/.local/opt/onebox, ярлык — в меню приложений.
# С root ставит в /opt/onebox и /usr/local/bin.
#
# Удаление: onebox-uninstall  или  этот файл с флагом --uninstall.
set -euo pipefail

APP_NAME="OneBox"
VERSION="26.1.1"

if [ "$(id -u)" -eq 0 ]; then
    PREFIX="/opt/onebox"
    BIN_DIR="/usr/local/bin"
    APPS_DIR="/usr/share/applications"
    ICON_ROOT="/usr/share/icons/hicolor"
else
    PREFIX="${HOME}/.local/opt/onebox"
    BIN_DIR="${HOME}/.local/bin"
    APPS_DIR="${HOME}/.local/share/applications"
    ICON_ROOT="${HOME}/.local/share/icons/hicolor"
fi
ICON_DIR="${ICON_ROOT}/512x512/apps"

refresh_caches() {
    if command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database "$APPS_DIR" >/dev/null 2>&1 || true
    fi
    if command -v gtk-update-icon-cache >/dev/null 2>&1; then
        gtk-update-icon-cache -f -t "$ICON_ROOT" >/dev/null 2>&1 || true
    fi
}

remove_app() {
    rm -rf "$PREFIX"
    rm -f "$BIN_DIR/onebox" "$BIN_DIR/onebox-uninstall"
    rm -f "$APPS_DIR/onebox.desktop"
    rm -f "$ICON_DIR/onebox.png"
    refresh_caches
    echo "OneBox удалён."
}

if [ "${1:-}" = "--uninstall" ]; then
    remove_app
    exit 0
fi

OFFSET="$(awk '/^__PAYLOAD_BELOW__$/ { print NR + 1; exit }' "$0")"
if [ -z "${OFFSET:-}" ]; then
    echo "Это шаблон установщика без полезной нагрузки." >&2
    echo "Используйте собранный файл OneBox-${VERSION}-linux-installer.run." >&2
    exit 1
fi

echo "Установка OneBox ${VERSION} в ${PREFIX}"
mkdir -p "$PREFIX"
tail -n +"$OFFSET" "$0" | tar xzf - -C "$PREFIX"

mkdir -p "$BIN_DIR" "$APPS_DIR" "$ICON_DIR"

cat > "$BIN_DIR/onebox" <<WRAPPER
#!/bin/sh
exec "$PREFIX/runtime/bin/java" -Donebox.home="$PREFIX" -cp "$PREFIX/lib/*" com.strela.onebox.desktop.MainKt "\$@"
WRAPPER
chmod +x "$BIN_DIR/onebox"

cp "$PREFIX/onebox.png" "$ICON_DIR/onebox.png"

cat > "$APPS_DIR/onebox.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=OneBox
Comment=VPN-клиент OneBox (xray)
Exec=$BIN_DIR/onebox
Icon=onebox
Terminal=false
Categories=Network;Security;
DESKTOP

# Отдельный деинсталлятор, чтобы не зависеть от исходного .run.
cat > "$PREFIX/uninstall.sh" <<UNINSTALL
#!/bin/sh
rm -rf "$PREFIX"
rm -f "$BIN_DIR/onebox" "$BIN_DIR/onebox-uninstall"
rm -f "$APPS_DIR/onebox.desktop" "$ICON_DIR/onebox.png"
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APPS_DIR" >/dev/null 2>&1 || true
command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -f -t "$ICON_ROOT" >/dev/null 2>&1 || true
echo "OneBox удалён."
UNINSTALL
chmod +x "$PREFIX/uninstall.sh"
ln -sf "$PREFIX/uninstall.sh" "$BIN_DIR/onebox-uninstall"

refresh_caches
echo
echo "Готово. Запуск: $BIN_DIR/onebox"
echo "Удаление:      $BIN_DIR/onebox-uninstall"
if [ "$(id -u)" -ne 0 ]; then
    case ":$PATH:" in
        *":$BIN_DIR:"*) ;;
        *) echo "Подсказка: добавьте $BIN_DIR в PATH." ;;
    esac
fi
exit 0
