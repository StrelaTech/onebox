#!/usr/bin/env bash
# Собирает Linux-установщики из уже подготовленного AppDir:
#   - универсальный self-extracting .run (без root, ставит в ~/.local)
#   - пакет Arch Linux (.pkg.tar.zst)
#   - пакет Debian/Ubuntu (.deb)
#   - пакет RPM для Fedora/RHEL/openSUSE (.rpm)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="${VERSION:-26.1.8}"
APPIMAGE_APPDIR="$ROOT/build/appimage/OneBox.AppDir"
APP="$APPIMAGE_APPDIR/usr/onebox"
ICON="$APPIMAGE_APPDIR/onebox.png"

echo "[1/5] подготовка приложения"
"$ROOT/scripts/build-appimage.sh" >/dev/null
test -x "$APP/onebox"
test -f "$APP/libonebox_core.so"
test -x "$APP/xray"
test -f "$ICON"

write_wrapper() {
    local dest="$1"
    local prefix="$2"
    cat > "$dest" <<WRAPPER
#!/bin/sh
PATH="$prefix/privbin:\$PATH"
export PATH
exec "$prefix/onebox" "\$@"
WRAPPER
    chmod +x "$dest"
}

write_privbin() {
    local root="$1"
    mkdir -p "$root/privbin"
    cat > "$root/privbin/ip" <<'EOF'
#!/bin/sh
exec sudo -n /usr/bin/ip "$@"
EOF
    cat > "$root/privbin/nft" <<'EOF'
#!/bin/sh
exec sudo -n /usr/bin/nft "$@"
EOF
    cat > "$root/privbin/resolvectl" <<'EOF'
#!/bin/sh
exec sudo -n /usr/bin/resolvectl "$@"
EOF
    cat > "$root/privbin/onebox-resolv" <<'EOF'
#!/bin/sh
exec sudo -n /usr/bin/tee /etc/resolv.conf >/dev/null
EOF
    chmod 0755 "$root/privbin/ip" "$root/privbin/nft" "$root/privbin/resolvectl" "$root/privbin/onebox-resolv"
}

write_sudoers() {
    local dest="$1"
    cat > "$dest" <<'EOF'
# OneBox: сетевые утилиты для TUN без ввода пароля (только эти команды).
ALL ALL=(root) NOPASSWD: /usr/bin/ip, /usr/bin/nft, /usr/bin/resolvectl, /usr/bin/tee /etc/resolv.conf
EOF
    chmod 0440 "$dest"
}

write_desktop() {
    local dest="$1"
    local exec_path="$2"
    cat > "$dest" <<DESKTOP
[Desktop Entry]
Type=Application
Name=OneBox
Comment=VPN-клиент OneBox (xray)
Exec=$exec_path %u
Icon=onebox
Terminal=false
Categories=Network;Security;
MimeType=x-scheme-handler/onebox;
DESKTOP
}

# ── Универсальный .run ─────────────────────────────────────────────────────
echo "[2/5] self-extracting .run"
STAGE="$ROOT/build/linux-installer"
rm -rf "$STAGE"
mkdir -p "$STAGE/onebox"
cp -a "$APP/." "$STAGE/onebox/"
cp "$ICON" "$STAGE/onebox/onebox.png"

RUN_OUT="$ROOT/dist/OneBox-${VERSION}-linux-installer.run"
{
    sed "s/^VERSION=.*/VERSION=\"${VERSION}\"/" "$ROOT/scripts/linux-installer.sh"
    echo "__PAYLOAD_BELOW__"
    tar czf - -C "$STAGE/onebox" .
} > "$RUN_OUT"
chmod +x "$RUN_OUT"

# ── Arch Linux ─────────────────────────────────────────────────────────────
echo "[3/5] пакет Arch Linux"
ARCH_ROOT="$ROOT/build/arch/onebox"
rm -rf "$ARCH_ROOT"
mkdir -p "$ARCH_ROOT/opt/onebox" \
         "$ARCH_ROOT/usr/bin" \
         "$ARCH_ROOT/usr/share/applications" \
         "$ARCH_ROOT/usr/share/icons/hicolor/512x512/apps"
cp -a "$APP/." "$ARCH_ROOT/opt/onebox/"
write_privbin "$ARCH_ROOT/opt/onebox"
patchelf --set-rpath /opt/onebox/lib "$ARCH_ROOT/opt/onebox/onebox"
write_wrapper "$ARCH_ROOT/usr/bin/onebox" "/opt/onebox"
mkdir -p "$ARCH_ROOT/etc/sudoers.d"
chmod 0750 "$ARCH_ROOT/etc/sudoers.d"
write_sudoers "$ARCH_ROOT/etc/sudoers.d/onebox"
cp "$ICON" "$ARCH_ROOT/usr/share/icons/hicolor/512x512/apps/onebox.png"
write_desktop "$ARCH_ROOT/usr/share/applications/onebox.desktop" "/usr/bin/onebox"

SIZE="$(du -sb "$ARCH_ROOT" | cut -f1)"
cat > "$ARCH_ROOT/.PKGINFO" <<PKGINFO
pkgname = onebox
pkgbase = onebox
pkgver = ${VERSION}-1
pkgdesc = VPN-клиент OneBox (Go + Flutter, FFI-ядро, отдельный xray)
url = https://github.com/StrelaTech/onebox
builddate = $(date +%s)
packager = Strela
size = ${SIZE}
arch = x86_64
license = MIT
depend = glibc
depend = gcc-libs
depend = zlib
depend = fontconfig
depend = gtk3
depend = libx11
depend = libxext
depend = libxrender
depend = libxi
depend = libxtst
depend = libxrandr
depend = mesa
depend = libcap
PKGINFO
cat > "$ARCH_ROOT/.INSTALL" <<'INSTALL'
post_install() {
    chmod 0440 /etc/sudoers.d/onebox 2>/dev/null || true
    setcap cap_net_admin+ep /opt/onebox/onebox 2>/dev/null || true
    setcap cap_net_admin+ep /opt/onebox/xray 2>/dev/null || true
    update-desktop-database -q /usr/share/applications 2>/dev/null || true
    gtk-update-icon-cache -q -t /usr/share/icons/hicolor 2>/dev/null || true
}
post_upgrade() {
    post_install
}
pre_remove() {
    rm -f /etc/sudoers.d/onebox
}
INSTALL

ARCH_OUT="$ROOT/dist/onebox-${VERSION}-1-x86_64.pkg.tar.zst"
rm -f "$ARCH_OUT"
(cd "$ARCH_ROOT" && tar --zstd -cf "$ARCH_OUT" \
    --owner=0 --group=0 .PKGINFO .INSTALL opt usr etc)

# ── Debian / Ubuntu ────────────────────────────────────────────────────────
echo "[4/5] пакет Debian"
DEB_ROOT="$ROOT/build/deb/onebox"
rm -rf "$DEB_ROOT"
mkdir -p "$DEB_ROOT/DEBIAN" \
         "$DEB_ROOT/opt/onebox" \
         "$DEB_ROOT/usr/bin" \
         "$DEB_ROOT/usr/share/applications" \
         "$DEB_ROOT/usr/share/icons/hicolor/512x512/apps"
cp -a "$APP/." "$DEB_ROOT/opt/onebox/"
write_privbin "$DEB_ROOT/opt/onebox"
patchelf --set-rpath /opt/onebox/lib "$DEB_ROOT/opt/onebox/onebox"
write_wrapper "$DEB_ROOT/usr/bin/onebox" "/opt/onebox"
mkdir -p "$DEB_ROOT/etc/sudoers.d"
chmod 0750 "$DEB_ROOT/etc/sudoers.d"
write_sudoers "$DEB_ROOT/etc/sudoers.d/onebox"
cp "$ICON" "$DEB_ROOT/usr/share/icons/hicolor/512x512/apps/onebox.png"
write_desktop "$DEB_ROOT/usr/share/applications/onebox.desktop" "/usr/bin/onebox"

INSTALLED_KB="$(du -sk "$DEB_ROOT" | cut -f1)"
cat > "$DEB_ROOT/DEBIAN/control" <<CONTROL
Package: onebox
Version: ${VERSION}
Architecture: amd64
Maintainer: Strela <onebox@strela.local>
Installed-Size: ${INSTALLED_KB}
Section: net
Priority: optional
Depends: libc6, libstdc++6, zlib1g, libgtk-3-0, libx11-6, libxext6, libxrender1, libxi6, libxtst6, libxrandr2, fontconfig, libgl1, libgcc-s1, libcap2-bin
Description: VPN-клиент OneBox (xray)
 Десктопный клиент OneBox на Go и Flutter с отдельным бинарём xray.
 Поддерживает TUN/Proxy, профили JSON, подписки и Kill Switch.
CONTROL
cat > "$DEB_ROOT/DEBIAN/postinst" <<'POSTINST'
#!/bin/sh
set -e
chmod 0440 /etc/sudoers.d/onebox 2>/dev/null || true
setcap cap_net_admin+ep /opt/onebox/onebox 2>/dev/null || true
setcap cap_net_admin+ep /opt/onebox/xray 2>/dev/null || true
update-desktop-database -q /usr/share/applications 2>/dev/null || true
gtk-update-icon-cache -q -t /usr/share/icons/hicolor 2>/dev/null || true
exit 0
POSTINST
cat > "$DEB_ROOT/DEBIAN/prerm" <<'PRERM'
#!/bin/sh
set -e
exit 0
PRERM
cat > "$DEB_ROOT/DEBIAN/postrm" <<'POSTRM'
#!/bin/sh
set -e
rm -f /etc/sudoers.d/onebox
exit 0
POSTRM
chmod 0755 "$DEB_ROOT/DEBIAN/postinst" "$DEB_ROOT/DEBIAN/prerm" "$DEB_ROOT/DEBIAN/postrm"

DEB_STAGE="$ROOT/build/deb"
(cd "$DEB_ROOT" && tar --owner=0 --group=0 -czf "$DEB_STAGE/control.tar.gz" -C DEBIAN .)
(cd "$DEB_ROOT" && tar --owner=0 --group=0 -czf "$DEB_STAGE/data.tar.gz" --exclude=./DEBIAN .)
printf '2.0\n' > "$DEB_STAGE/debian-binary"
DEB_OUT="$ROOT/dist/OneBox-${VERSION}-amd64.deb"
rm -f "$DEB_OUT"
(cd "$DEB_STAGE" && ar rc "$DEB_OUT" debian-binary control.tar.gz data.tar.gz)

# ── RPM (Fedora / RHEL / openSUSE) ─────────────────────────────────────────
echo "[5/5] пакет RPM"
RPM_TOP="$ROOT/build/rpm"
rm -rf "$RPM_TOP"
RPM_STAGE="$RPM_TOP/stage"
RPM_ROOT="$RPM_STAGE/root"
mkdir -p "$RPM_ROOT/opt/onebox" \
         "$RPM_ROOT/usr/bin" \
         "$RPM_ROOT/usr/share/applications" \
         "$RPM_ROOT/usr/share/icons/hicolor/512x512/apps"
cp -a "$APP/." "$RPM_ROOT/opt/onebox/"
write_privbin "$RPM_ROOT/opt/onebox"
patchelf --set-rpath /opt/onebox/lib "$RPM_ROOT/opt/onebox/onebox"
write_wrapper "$RPM_ROOT/usr/bin/onebox" "/opt/onebox"
mkdir -p "$RPM_ROOT/etc/sudoers.d"
chmod 0750 "$RPM_ROOT/etc/sudoers.d"
write_sudoers "$RPM_ROOT/etc/sudoers.d/onebox"
cp "$ICON" "$RPM_ROOT/usr/share/icons/hicolor/512x512/apps/onebox.png"
write_desktop "$RPM_ROOT/usr/share/applications/onebox.desktop" "/usr/bin/onebox"

mkdir -p "$RPM_TOP"/{BUILD,RPMS,SOURCES,SPECS,SRPMS}
cat > "$RPM_TOP/onebox.spec" <<SPEC
Name: onebox
Version: ${VERSION}
Release: 1
Summary: VPN client OneBox (xray)
License: MIT
URL: https://github.com/StrelaTech/onebox
BuildArch: x86_64
Requires: sudo
Requires: (iproute or iproute2)
Requires: nftables
Requires: systemd
Requires: (libcap or libcap2)

%description
Desktop VPN client OneBox built with Go and Flutter, FFI core and bundled xray.
Supports TUN/Proxy modes, JSON profiles, subscriptions and Kill Switch.

%install
mkdir -p %{buildroot}
cp -a %{stage}/. %{buildroot}/

%files
/opt/onebox
/usr/bin/onebox
/usr/share/applications/onebox.desktop
/usr/share/icons/hicolor/512x512/apps/onebox.png
%config(noreplace) /etc/sudoers.d/onebox

%post
chmod 0440 /etc/sudoers.d/onebox 2>/dev/null || true
setcap cap_net_admin+ep /opt/onebox/onebox 2>/dev/null || true
setcap cap_net_admin+ep /opt/onebox/xray 2>/dev/null || true
update-desktop-database -q /usr/share/applications 2>/dev/null || true
gtk-update-icon-cache -q -t /usr/share/icons/hicolor 2>/dev/null || true

%preun
if [ \$1 -eq 0 ]; then
    rm -f /etc/sudoers.d/onebox
fi
SPEC

rpmbuild -bb \
    --define "_topdir $RPM_TOP" \
    --define "stage $RPM_ROOT" \
    --target x86_64 \
    "$RPM_TOP/onebox.spec" >/dev/null
RPM_OUT="$ROOT/dist/OneBox-${VERSION}-1.x86_64.rpm"
rm -f "$RPM_OUT"
cp "$RPM_TOP/RPMS/x86_64/onebox-${VERSION}-1.x86_64.rpm" "$RPM_OUT"

echo
echo "Готово:"
ls -lh "$RUN_OUT" "$ARCH_OUT" "$DEB_OUT" "$RPM_OUT"
