# OneBox — FAQ

Ответы на частые вопросы о OneBox: правах на Linux, режимах работы, данных, анимациях и диагностике.

- [Общие вопросы](#общие-вопросы)
- [Linux и права TUN](#linux-и-права-tun)
- [Данные и сеть](#данные-и-сеть)
- [Интерфейс](#интерфейс)
- [Диагностика](#диагностика)

---

## Общие вопросы

### Нужны ли root-права для работы OneBox на Linux?

Нет для Proxy-режима и интерфейса. Для режима **TUN** и **Kill Switch** нужны две вещи:

1. `CAP_NET_ADMIN` у процесса OneBox — чтобы открыть `/dev/net/tun` и выполнить `TUNSETIFF`.
2. Root-доступ к `ip`, `nft` и `resolvectl` — чтобы настроить интерфейс `onebox0`, policy routing, DNS и nftables.

В пакетах Arch, Debian/Ubuntu, Fedora/RHEL/openSUSE и в `.run`, запущенном через `sudo`, права настраиваются автоматически. Для `.run` от обычного пользователя и AppImage нужна ручная настройка — см. [Linux и права TUN](#linux-и-права-tun).

### Почему нельзя просто запустить всё от root?

Можно, но не нужно: GUI и xray получили бы лишние привилегии. OneBox выдаёт capability только Flutter-бинарю, а сетевые команды выполняет через узкие sudo-обёртки `/opt/onebox/privbin/{ip,nft,resolvectl}` с правилом `/etc/sudoers.d/onebox`. Сам xray запускается дочерним процессом от того же пользователя и получает готовый TUN-fd как fd 3.

### Почему xray — отдельный бинарь, а не встроен в приложение?

Так проще обновлять ядро xray независимо от Flutter/Go-ядра, а также использовать разные сборки под платформы. OneBox передаёт xray временный JSON-конфиг и (в TUN-режиме) файловый дескриптор туннеля.

### Приложение собирает статистику или требует аккаунт?

Нет. Аккаунта, рекламы, аналитики и телеметрии нет; сетевые запросы идут только к выбранным подпискам/серверам и зеркалам geo-файлов.

### Как удалить OneBox?

Пакетным менеджером (`sudo pacman -R onebox`, `sudo apt remove onebox`, `sudo dnf remove onebox`) либо для `.run` — `onebox-uninstall` (или `./OneBox-...run --uninstall`). Пакеты и `.run` удаляют `/etc/sudoers.d/onebox`; данные пользователя при удалении пакета не затрагиваются.

---

## Linux и права TUN

### Права настроятся автоматически, если я скачаю пакет?

| Способ установки | Настройка прав |
|---|---|
| Arch: `sudo pacman -U onebox-<версия>-1-x86_64.pkg.tar.zst` | **Да**, в `post_install`: `setcap`, sudo-обёртки, `/etc/sudoers.d/onebox`, ярлык и иконка. |
| Debian/Ubuntu: `sudo apt install ./OneBox-<версия>-amd64.deb` | **Да**, в `postinst`. |
| Fedora/RHEL/Rocky/Alma/openSUSE: `sudo dnf install ./OneBox-<версия>-1.x86_64.rpm` | **Да**, в `%post`. |
| `.run` от root: `sudo ./OneBox-<версия>-linux-installer.run` | **Да**: ставит в `/opt/onebox`, патчит `RUNPATH`, выдаёт `setcap`, создаёт sudoers и обёртки. |
| `.run` от пользователя: `./OneBox-<версия>-linux-installer.run` | **Нет**: ставит в `~/.local/opt/onebox`, TUN нужно настраивать вручную. |
| AppImage | **Нет**: ничего не устанавливает и права не меняет. |

Пакетам нужны `sudo`, `ip`/`nft`/`resolvectl` и `setcap` (пакет `libcap`/`libcap2`). В `.deb`/Arch/RPM они указаны в зависимостях; для `.run` установите их заранее.

### `.run` от root (рекомендуется для TUN)

```bash
chmod +x OneBox-26.1.2-linux-installer.run
sudo ./OneBox-26.1.2-linux-installer.run
```

Скрипт создаст `/opt/onebox`, пропишет абсолютный `RUNPATH=/opt/onebox/lib` (обязательно при включённой capability), выдаст `cap_net_admin+ep` и настроит `/etc/sudoers.d/onebox`. Проверка:

```bash
getcap /opt/onebox/onebox
# /opt/onebox/onebox cap_net_admin=ep

sudo visudo -cf /etc/sudoers.d/onebox
# /etc/sudoers.d/onebox: parsed OK
```

### `.run` от обычного пользователя

Установщик поставит приложение в `~/.local/opt/onebox`, ярлык — в `~/.local/share/applications`, а обёртку — в `~/.local/bin/onebox`. В этом режиме доступны Proxy-режим и UI, но TUN не заработает без ручной настройки. Есть два пути:

**Вариант 1 — переустановить от root** (проще):

```bash
~/.local/bin/onebox-uninstall
sudo ./OneBox-26.1.2-linux-installer.run
```

**Вариант 2 — настроить права вручную** (нужны `patchelf` и `libcap`):

```bash
PREFIX="$HOME/.local/opt/onebox"

# Абсолютный RUNPATH: при file capability ld.so игнорирует $ORIGIN/lib.
sudo patchelf --set-rpath "$PREFIX/lib" "$PREFIX/onebox"
sudo setcap cap_net_admin+ep "$PREFIX/onebox"

# Разрешить только сетевые утилиты без пароля.
printf '%s ALL=(root) NOPASSWD: /usr/bin/ip, /usr/bin/nft, /usr/bin/resolvectl\n' "$USER" \
  | sudo tee /etc/sudoers.d/onebox >/dev/null
sudo chmod 0440 /etc/sudoers.d/onebox
sudo visudo -cf /etc/sudoers.d/onebox
```

Проверьте, что обёртки `$PREFIX/privbin/*` указывают на реальные пути утилит (`command -v ip nft resolvectl`). В некоторых дистрибутивах `nft`/`resolvectl` лежат в `/usr/sbin` — тогда поправьте пути и в обёртках, и в `/etc/sudoers.d/onebox`.

### AppImage

AppImage монтируется через FUSE и не устанавливает файлы в систему, поэтому `setcap` на него не сработает, а sudoers сам не создастся. Варианты:

- **Проще всего** — использовать дистрибутивный пакет (`.deb`, Arch, RPM) или `.run` от root: там TUN настраивается автоматически.
- **Использовать AppImage без root** — доступен режим Proxy (`127.0.0.1:10808`) и интерфейс.
- **Распаковать AppImage и настроить TUN вручную**:

```bash
mkdir -p "$HOME/onebox-app"
cd "$HOME/onebox-app"
chmod +x ../OneBox-26.1.2-x86_64.AppImage
../OneBox-26.1.2-x86_64.AppImage --appimage-extract
PREFIX="$HOME/onebox-app/squashfs-root/usr/onebox"

sudo patchelf --set-rpath "$PREFIX/lib" "$PREFIX/onebox"
sudo setcap cap_net_admin+ep "$PREFIX/onebox"
printf '%s ALL=(root) NOPASSWD: /usr/bin/ip, /usr/bin/nft, /usr/bin/resolvectl\n' "$USER" \
  | sudo tee /etc/sudoers.d/onebox >/dev/null
sudo chmod 0440 /etc/sudoers.d/onebox

# Запуск распакованной версии (обёртка с privbin в PATH):
PATH="$PREFIX/privbin:$PATH" "$PREFIX/onebox"
```

> ⚠️ `/etc/sudoers.d/onebox` разрешает любому локальному пользователю запускать `ip`, `nft` и `resolvectl` от root без пароля. Это осознанный компромисс ради TUN без запуска GUI от root; при необходимости замените `ALL` в правиле на конкретного пользователя.

### Что делает Kill Switch на Linux?

Создаёт nftables-таблицу `inet onebox` с политикой `drop` для output, разрешая только loopback, трафик через `onebox0`, established/related соединения и адрес VPN-сервера. При отключении таблица удаляется.

### Как устроен Linux TUN и маршрутизация?

`vpn_linux.go` открывает `/dev/net/tun` (`IFF_TUN | IFF_NO_PI`), включает неблокирующий режим и отдаёт fd дочернему xray как fd 3 (`xray.tun.fd=3`). Затем ядро настраивает сеть:

1. `ip link set onebox0 mtu <MTU> up`, адреса `172.19.0.1/32` и `fd00::1/128`.
2. Таблица маршрутизации `100` с default-маршрутом через `onebox0` и правило `ip rule priority 100 lookup 100`.
3. Правила `priority 50` в `main` для адреса VPN-сервера и исключённых CIDR — чтобы соединение с сервером и локальные сети не уходили в туннель.
4. `resolvectl dns onebox0 1.1.1.1 8.8.8.8` и `domain ~.` для DNS через туннель (если `resolvectl` доступен).
5. Kill Switch: nftables-таблица `inet onebox`, hook `output`, policy `drop`, исключения для `lo`, `onebox0`, established/related и адреса сервера.

При закрытии сессии правила, маршруты, DNS и интерфейс удаляются. При аварийном завершении процесса могут остаться правила `ip rule`/таблица `100` — их можно удалить вручную (`sudo ip rule del priority 100 lookup 100`).

---

## Данные и сеть

### Где хранятся настройки, подписки и логи?

В каталоге данных приложения:

- **Linux** — `~/.local/share/com.strela.onebox/data` (`settings.json`, `profiles.json`, `user_config.json`, `logs.log`, кэш `xray/geo*.dat`).
- **Android** — приватный каталог приложения.
- **Windows** — `%APPDATA%` приложения.

Данные не отправляются на серверы OneBox.

### Почему при первом подключении скачиваются geoip.dat и geosite.dat?

Они не входят в APK/пакеты, чтобы уменьшить размер. Ядро лениво скачивает их с зеркал и кэширует рядом с данными; при отсутствии сети используются правила без geo-списков.

### Как работает ping через Proxy?

Для проверки задержки ядро временно поднимает отдельный xray с локальным SOCKS-inbound на свободном порту и делает HTTP/TCP-запрос через него; после проверки процесс и временный конфиг удаляются.

---

## Интерфейс

### Как отключить анимации?

«Настройки» → «Внешний вид» → «Анимации». Переключатель сохраняется в `settings.json` и отключает анимации пузырей, кнопки подключения, вкладок, карточек и индикаторов.

### Почему в нижнем меню три пузыря и свечение?

Это навигация по трём вкладкам: у невыбранной вкладки контурная иконка, у выбранной — закрашенная и раскрытая пилюля с подписью. Фоновых пузырей и орбит вокруг кнопки подключения нет.

---

## Диагностика

### Почему возникает ошибка `liburl_launcher_linux_plugin.so: cannot open shared object file`?

Flutter ставит `RUNPATH=$ORIGIN/lib`. Когда на бинарь добавляется file capability, ядро включает secure-execution mode, и ld.so перестаёт искать библиотеки по `$ORIGIN`. Пакеты прописывают абсолютный `RUNPATH=/opt/onebox/lib` через `patchelf`; при ручной установке это нужно сделать самостоятельно.

### Если TUN не подключается

- `ioctl TUNSETIFF: operation not permitted` — у бинаря нет `cap_net_admin+ep` или ядро не загрузило модуль `tun`. Проверьте `getcap` и `ls -l /dev/net/tun`.
- `liburl_launcher_linux_plugin.so: cannot open shared object file` — у бинаря с capability остался относительный `RUNPATH=$ORIGIN/lib`. Нужен `patchelf --set-rpath /opt/onebox/lib /opt/onebox/onebox` (пакеты делают это сами).
- `sudo: a password is required` — нет `/etc/sudoers.d/onebox` или пути утилит не совпадают с правилом.
- `nft: command not found` / `resolvectl: command not found` — установите `nftables` и `systemd` (или используйте Proxy-режим).
