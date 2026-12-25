#!/usr/bin/env bash
# Установщик OneBox для Linux (любой дистрибутив).
# Работает без root: ставит в ~/.local/opt/onebox, ярлык — в меню приложений.
# С root ставит в /opt/onebox и /usr/local/bin.
#
# Удаление: onebox-uninstall  или  этот файл с флагом --uninstall.
set -euo pipefail

APP_NAME="OneBox"
VERSION="26.1.8"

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
    rm -f /etc/sudoers.d/onebox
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

mkdir -p "$PREFIX/privbin"
cat > "$PREFIX/privbin/ip" <<'EOF'
#!/bin/sh
exec sudo -n /usr/bin/ip "$@"
EOF
cat > "$PREFIX/privbin/nft" <<'EOF'
#!/bin/sh
exec sudo -n /usr/bin/nft "$@"
EOF
cat > "$PREFIX/privbin/resolvectl" <<'EOF'
#!/bin/sh
exec sudo -n /usr/bin/resolvectl "$@"
EOF
cat > "$PREFIX/privbin/onebox-resolv" <<'EOF'
#!/bin/sh
exec sudo -n /usr/bin/tee /etc/resolv.conf >/dev/null
EOF
chmod 0755 "$PREFIX/privbin/ip" "$PREFIX/privbin/nft" "$PREFIX/privbin/resolvectl" "$PREFIX/privbin/onebox-resolv"

cat > "$BIN_DIR/onebox" <<WRAPPER
#!/bin/sh
PATH="$PREFIX/privbin:\$PATH"
export PATH
exec "$PREFIX/onebox" "\$@"
WRAPPER
chmod +x "$BIN_DIR/onebox"

if [ "$(id -u)" -eq 0 ]; then
    # Для TUN нужен CAP_NET_ADMIN. File capability включает secure-execution mode,
    # поэтому RUNPATH делаем абсолютным, а ip/nft/resolvectl вызываем через sudo.
    if command -v patchelf >/dev/null 2>&1; then
        patchelf --set-rpath "$PREFIX/lib" "$PREFIX/onebox" 2>/dev/null || true
    fi
    if command -v setcap >/dev/null 2>&1; then
        setcap cap_net_admin+ep "$PREFIX/onebox" 2>/dev/null || true
        setcap cap_net_admin+ep "$PREFIX/xray" 2>/dev/null || true
    fi
    cat > /etc/sudoers.d/onebox <<'EOF'
# OneBox: сетевые утилиты для TUN без ввода пароля (только эти команды).
ALL ALL=(root) NOPASSWD: /usr/bin/ip, /usr/bin/nft, /usr/bin/resolvectl, /usr/bin/tee /etc/resolv.conf
EOF
    chmod 0440 /etc/sudoers.d/onebox
fi

cp "$PREFIX/onebox.png" "$ICON_DIR/onebox.png"

cat > "$APPS_DIR/onebox.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=OneBox
Comment=VPN-клиент OneBox (xray)
Exec=$BIN_DIR/onebox %u
Icon=onebox
Terminal=false
Categories=Network;Security;
MimeType=x-scheme-handler/onebox;
DESKTOP

# Отдельный деинсталлятор, чтобы не зависеть от исходного .run.
cat > "$PREFIX/uninstall.sh" <<UNINSTALL
#!/bin/sh
rm -rf "$PREFIX"
rm -f "$BIN_DIR/onebox" "$BIN_DIR/onebox-uninstall"
rm -f "$APPS_DIR/onebox.desktop" "$ICON_DIR/onebox.png"
rm -f /etc/sudoers.d/onebox 2>/dev/null || true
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
    echo "Для режима TUN установите пакет с root-правами (Arch/Debian) или настройте CAP_NET_ADMIN."
fi
exit 0
