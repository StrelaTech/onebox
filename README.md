<div align="center">

# OneBox

**VPN-клиент для Android, Linux и Windows на xray-core: подписки, серверы и подключение в одном приложении.**

[![License: GPL-3.0](https://img.shields.io/badge/License-GPL--3.0-blue.svg)](LICENSE/GPL-3.0.txt)
![Android 7.0+](https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white)
![Linux](https://img.shields.io/badge/Linux-x86__64-FCC624?logo=linux&logoColor=black)
![Windows](https://img.shields.io/badge/Windows-x64-0078D6?logo=windows&logoColor=white)
![Go](https://img.shields.io/badge/Go-1.27-00ADD8?logo=go&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white)
![Version](https://img.shields.io/github/v/release/StrelaTech/onebox?label=Version&color=orange)

[Возможности](#-возможности) · [Быстрый старт](#-быстрый-старт) · [Скачать](#-скачать) · [Права Linux](#-права-для-linux-tun) · [FAQ](#-faq) · [Сборка](#-сборка-из-исходников) · [Архитектура](#-архитектура) · [Релизы](#-релизы)

</div>

---

OneBox — клиент для Android, Linux и Windows, работающий поверх [xray-core](https://github.com/XTLS/Xray-core). Вставьте ссылку на подписку или отсканируйте QR-код — приложение загрузит список серверов, покажет срок действия и остаток трафика, проверит задержку и подключится в одно нажатие.

Приложение не требует аккаунта, не содержит рекламы и аналитики. Подписки и настройки хранятся только на устройстве. Код распространяется по лицензии [GPL-3.0](LICENSE/GPL-3.0.txt).

🌐 **Сайт проекта:** [strelatech.github.io/onebox](https://strelatech.github.io/onebox/) — лендинг и веб-FAQ (исходники в [`site/`](site/), деплой через GitHub Pages).

## ✨ Возможности

### 📡 Подписки и серверы

- **Импорт в любом виде** — ссылка `https://`, QR-код, вставка из буфера или ручной ввод. Формат определяется автоматически.
- **Отдельный профиль для каждой URL-подписки** — повторная вставка того же URL обновляет её, а не создаёт дубль.
- **Ручной импорт без подписки** — ссылки `vless://`, `vmess://`, `trojan://`, `ss://`, `socks://`, `hy2://`, `freedom://`, списки ссылок, Base64-подписки и готовые JSON-конфиги xray-core складываются в профиль «Серверы».
- **Метаданные из заголовков** — название, описание, дата окончания, потраченный трафик и лимит (`Profile-Title`, `Announce`, `Subscription-Userinfo`), а также `support-url` и `profile-web-page-url` с кнопками «Поддержка» и «Сайт» в карточке подписки. В настройках подписок можно выбрать, какие метаданные использовать, а какие игнорировать.
- **Несколько подписок** — переключение между профилями, удаление отдельных серверов, сортировка по порядку в подписке, пингу или имени, поиск по серверам и изменение порядка подписок перетаскиванием.
- **Автовыбор сервера** — включён по умолчанию: пингует все серверы и подключает самый быстрый; в настройках можно исключить провайдера или отдельный сервер либо ограничиться одним провайдером.
- **Автообновление** — по расписанию от 30 минут до 24 часов либо только вручную; по умолчанию каждые 6 часов, а если провайдер передал `profile-update-interval`, используется его интервал.
- **Заголовки запросов** — `User-Agent`, `Accept`, `X-HWID` (стабильный UUID устройства), `X-Device-Model`, `X-Device-OS`, `X-Device-OS-Version`, `X-App-Version`, `X-Platform`.
- **Отправка HWID** — включается отдельным переключателем (по умолчанию включена) и обязательна в режиме маскировки под Happ.
- **Свой User-Agent** — для провайдеров, которые различают клиентов по заголовку запроса.
- **Режим «Маскироваться под Happ»** — включён по умолчанию; отправляет `User-Agent: Happ/3.26.1` и `X-App-Version: 3.26.1` с остальными теми же заголовками (переключается в настройках подписок).
- **Проверка задержки** — отдельный сервер, все серверы или провайдеры; методы via Proxy GET/HEAD, TCP и ICMP, настраиваемый тайм-аут и URL пробы.
- **Deep links** — `onebox://connect` (подключиться к последнему выбранному серверу), `onebox://disconnect`, `onebox://import/{base64}`, `onebox://add/{url}`, а также `onebox://routing/add/{base64}` (добавить источник GeoIP/GeoSite) и `onebox://routing/onadd/{base64}` (добавить и выбрать).
- **Только `https://`** — незащищённые подписки с учётными данными отклоняются.

### 🔌 Подключение

- **Три платформы** — Android (`VpnService`), Linux (`/dev/net/tun` + policy routing/nftables) и Windows (Wintun + PowerShell/Windows Firewall).
- **Три режима** — `TUN` (весь трафик через туннель), `Proxy` (локальный SOCKS на `127.0.0.1:10808`) и `TUN + Proxy` (оба сразу).
- **Одно нажатие** — подключение и отключение с главного экрана, постоянное уведомление о статусе на Android.
- **Статистика сессии** — время подключения и живой счётчик отправленного и полученного трафика.
- **Kill Switch** — блокировка интернета, пока VPN не подключён.
- **Автоподключение** — при запуске приложения и автозапуск при входе в систему на Linux/Windows (после перезагрузки — на Android).
- **Блокировка рекламы** — рекламные и трекинговые домены уходят в `blackhole`; отключается в настройках.

### ⚙️ Настройка сети

- **MTU и тип IP** — ручной MTU туннеля, предпочтение IPv4/IPv6 или автоматический выбор.
- **Фрагментация TLS** — обход блокировок по сигнатурам пакетов: набор пакетов, длина и интервал фрагментов.
- **MUX** — мультиплексирование соединений с лимитами TCP и XUDP.
- **Расширенные параметры** — тайм-аут простоя, лимиты соединений, исключённые из туннеля IP-диапазоны (CIDR).
- **GeoIP/GeoSite** — `geoip.dat` и `geosite.dat` не входят в APK: они лениво скачиваются с зеркал при первом подключении и кэшируются в приватном каталоге приложения. В настройках маршрутизации можно выбрать источники GeoIP и GeoSite (`v2fly`, `Loyalsoldier`) или добавить свои URL `geoip.dat`/`geosite.dat`.

### 🎨 Интерфейс

- **Flutter + дизайн-кит SUI** — единый интерфейс для Android, Android TV, Linux и Windows; исходники SUI лежат в `app/packages/sui`. Поддерживается пульт/D-pad Android TV и баннер приложения.
- **Поиск настроек** — строка поиска во вкладке «Настройки» находит нужный раздел по названию и ключевым словам.
- **Полные тексты лицензий** — в разделе «О приложении» → «Лицензии» доступны канонические тексты GPL-3.0, MPL-2.0, Apache-2.0, MIT и BSD-3-Clause.
- **Плавающее нижнее меню** — три пузыря-вкладки со свечением; у выбранной вкладки закрашенная иконка и раскрывающаяся пилюля с подписью. Анимации можно полностью отключить в настройках внешнего вида.
- **Пять тем** — системная, светлая, тёмная, зелёная и AMOLED-чёрная.
- **Четыре языка** — русский, английский, персидский и китайский; режим «Авто» следует системной локали.
- **Четыре размера текста** — от мелкого до очень крупного.
- **Диагностика** — журнал с поиском, настраиваемым сроком хранения (от 1 дня до бессрочно), экспортом и очисткой. На Linux/Windows кнопка экспорта сохраняет `onebox-logs-*.txt` через диалог выбора файла, на Android открывает меню «Поделиться».
- **Сброс настроек** одним действием в разделе «О приложении».

## 📋 Поддерживаемые протоколы

| Протокол | Ссылка | Транспорты и безопасность |
|----------|--------|---------------------------|
| **VLESS** | `vless://` | TCP, WebSocket, gRPC, HTTPUpgrade, XHTTP; TLS, Reality |
| **VMess** | `vmess://` | TCP, WebSocket, gRPC, HTTPUpgrade, XHTTP; TLS |
| **Trojan** | `trojan://` | TCP, WebSocket, gRPC, HTTPUpgrade, XHTTP; TLS |
| **Shadowsocks** | `ss://` | SIP002 и legacy-формат |
| **Hysteria2** | `hy2://`, `hysteria2://` | QUIC + TLS, обфускация Salamander |
| **SOCKS** | `socks://`, `socks5://` | SOCKS5, в том числе с логином и паролем |
| **Freedom** | `freedom://`, `direct://` | Прямое подключение без прокси |
| **JSON-конфиг** | строка/буфер обмена | Любой конфиг, который понимает xray-core |

## 🚀 Быстрый старт

1. **Установите приложение.** На Android скачайте APK со [страницы Releases](https://github.com/StrelaTech/onebox/releases). На Linux используйте AppImage, `.run`, `.deb`, RPM или пакет Arch. На Windows — `setup.exe` или zip-архив.
2. **Добавьте подписку.** Откройте вкладку **«Серверы»** → **«Добавить»** и вставьте ссылку от провайдера, отсканируйте QR-код или вставьте данные из буфера. Если подписки нет, подойдёт отдельная ссылка на сервер, Base64-строка или JSON-конфиг.
3. **Проверьте сервер.** Нажмите кнопку ping рядом с сервером или «Проверить все», чтобы выбрать самый быстрый.
4. **Подключитесь.** На вкладке **«Главная»** нажмите «Подключиться». На Android подтвердите системный запрос на создание VPN-соединения. На Linux могут понадобиться права root/`CAP_NET_ADMIN` и утилиты `ip`, `nft`, `resolvectl`, `tee`; на Windows приложение запрашивает права администратора.

   Пакеты Arch/Debian/RPM при установке выдают `/opt/onebox/onebox` capability `cap_net_admin+ep` (с абсолютным `RUNPATH /opt/onebox/lib`), ставят sudo-обёртки `/opt/onebox/privbin/{ip,nft,resolvectl,onebox-resolv}` и правило `/etc/sudoers.d/onebox` только для этих команд. Поэтому TUN работает без запуска всего приложения от root. Для `.run` и AppImage права нужно настроить отдельно — см. [Права для Linux (TUN)](#-права-для-linux-tun).
5. **Настройте под себя.** Во вкладке **«Настройки»** доступны тема, язык, размер текста, режим подключения, Kill Switch, автозапуск, параметры сети и подписок.

## 📥 Скачать

Актуальная версия и все файлы — на [странице Releases](https://github.com/StrelaTech/onebox/releases). Номер версии задаётся в [`app/pubspec.yaml`](app/pubspec.yaml) (`version`) и в Go-ядре (`core/internal/rpc/rpc.go`, `AppVersion`).

| Файл | Описание |
|------|----------|
| `OneBox-<версия>-arm64-v8a.apk` | Android ARM64 (основные устройства) |
| `OneBox-<версия>-armeabi-v7a.apk` | Android 32-битный ARM |
| `OneBox-<версия>-x86_64.apk` | Android x86_64 (эмуляторы) |
| `OneBox-<версия>-universal.apk` | Универсальный APK со всеми тремя ABI |
| `OneBox-<версия>-x86_64.AppImage` | Linux x86_64 одним файлом |
| `OneBox-<версия>-linux-installer.run` | Установщик Linux: без root ставит в `~/.local`, от root — в `/opt/onebox` с настройкой TUN |
| `OneBox-<версия>-amd64.deb` | Пакет Debian/Ubuntu/Mint/Pop!_OS |
| `onebox-<версия>-1-x86_64.pkg.tar.zst` | Пакет Arch Linux/Manjaro/EndeavourOS |
| `OneBox-<версия>-1.x86_64.rpm` | Пакет Fedora/RHEL/Rocky/Alma/openSUSE |
| `OneBox-<версия>-setup.exe` | Установщик Windows x64 |
| `OneBox-windows-x64.zip` | Портативная сборка Windows x64 |
| `SHA256SUMS.txt` | Контрольные суммы всех файлов релиза |

Перед установкой сверьте файлы с контрольными суммами:

```bash
sha256sum -c SHA256SUMS.txt
```

---

## 🔐 Права для Linux (TUN)

В режиме **Proxy** приложение поднимает локальный SOCKS5 на `127.0.0.1:10808` и работает от обычного пользователя — root-права не нужны. Для режима **TUN** и **Kill Switch** нужны две вещи:

1. `CAP_NET_ADMIN` у процесса OneBox — чтобы открыть `/dev/net/tun` и выполнить `TUNSETIFF`.
2. Запуск `ip`, `nft`, `resolvectl` и `tee /etc/resolv.conf` от root — чтобы настроить интерфейс `onebox0`, policy routing, DNS (включая резервную запись `/etc/resolv.conf`) и nftables.

OneBox не запускается целиком от root: capability выдаётся только бинарю, а сетевые утилиты вызываются через sudo-обёртки `/opt/onebox/privbin/{ip,nft,resolvectl,onebox-resolv}` с правилом `/etc/sudoers.d/onebox`.

### Что происходит при установке

| Способ установки | Настройка прав |
|---|---|
| Arch: `sudo pacman -U onebox-<версия>-1-x86_64.pkg.tar.zst` | Автоматически в `post_install`: `setcap`, sudo-обёртки, `/etc/sudoers.d/onebox`, ярлык и иконка. |
| Debian/Ubuntu: `sudo apt install ./OneBox-<версия>-amd64.deb` | Автоматически в `postinst`. |
| Fedora/RHEL/openSUSE: `sudo dnf install ./OneBox-<версия>-1.x86_64.rpm` | Автоматически в `%post`. |
| `.run` от root: `sudo ./OneBox-<версия>-linux-installer.run` | Автоматически: ставит в `/opt/onebox`, патчит `RUNPATH`, выдаёт `setcap`, создаёт sudoers и обёртки. |
| `.run` от пользователя: `./OneBox-<версия>-linux-installer.run` | Ставит в `~/.local/opt/onebox`, но **не** настраивает TUN. Нужны ручные шаги ниже. |
| AppImage | Ничего не устанавливает и **не** настраивает права. Нужны ручные шаги ниже. |

Пакетам нужны `sudo`, `ip`/`nft`/`resolvectl`/`tee` и `setcap` (пакет `libcap`/`libcap2`). В `.deb`/Arch/RPM они указаны в зависимостях; для `.run` установите их заранее.

### `.run` от root (рекомендуется для TUN)

```bash
chmod +x OneBox-26.1.6-linux-installer.run
sudo ./OneBox-26.1.6-linux-installer.run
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
sudo ./OneBox-26.1.6-linux-installer.run
```

**Вариант 2 — настроить права вручную** (нужны `patchelf` и `libcap`):

```bash
PREFIX="$HOME/.local/opt/onebox"

# Абсолютный RUNPATH: при file capability ld.so игнорирует $ORIGIN/lib.
sudo patchelf --set-rpath "$PREFIX/lib" "$PREFIX/onebox"
sudo setcap cap_net_admin+ep "$PREFIX/onebox"

# Разрешить только сетевые утилиты без пароля.
printf '%s ALL=(root) NOPASSWD: /usr/bin/ip, /usr/bin/nft, /usr/bin/resolvectl, /usr/bin/tee /etc/resolv.conf\n' "$USER" \
  | sudo tee /etc/sudoers.d/onebox >/dev/null
sudo chmod 0440 /etc/sudoers.d/onebox
sudo visudo -cf /etc/sudoers.d/onebox
```

Проверьте, что обёртки `$PREFIX/privbin/*` указывают на реальные пути утилит (`command -v ip nft resolvectl tee`). В некоторых дистрибутивах `nft`/`resolvectl` лежат в `/usr/sbin` — тогда поправьте пути и в обёртках, и в `/etc/sudoers.d/onebox`.

### AppImage

AppImage монтируется через FUSE и не устанавливает файлы в систему, поэтому `setcap` на него не сработает, а sudoers сам не создастся. Варианты:

- **Проще всего** — использовать дистрибутивный пакет (`.deb`, Arch, RPM) или `.run` от root: там TUN настраивается автоматически.
- **Использовать AppImage без root** — доступен режим Proxy (`127.0.0.1:10808`) и интерфейс.
- **Распаковать AppImage и настроить TUN вручную**:

```bash
mkdir -p "$HOME/onebox-app"
cd "$HOME/onebox-app"
chmod +x ../OneBox-26.1.6-x86_64.AppImage
../OneBox-26.1.6-x86_64.AppImage --appimage-extract
PREFIX="$HOME/onebox-app/squashfs-root/usr/onebox"

sudo patchelf --set-rpath "$PREFIX/lib" "$PREFIX/onebox"
sudo setcap cap_net_admin+ep "$PREFIX/onebox"
printf '%s ALL=(root) NOPASSWD: /usr/bin/ip, /usr/bin/nft, /usr/bin/resolvectl, /usr/bin/tee /etc/resolv.conf\n' "$USER" \
  | sudo tee /etc/sudoers.d/onebox >/dev/null
sudo chmod 0440 /etc/sudoers.d/onebox

# Запуск распакованной версии (обёртка с privbin в PATH):
PATH="$PREFIX/privbin:$PATH" "$PREFIX/onebox"
```

> ⚠️ `/etc/sudoers.d/onebox` разрешает любому локальному пользователю запускать `ip`, `nft`, `resolvectl` и `tee /etc/resolv.conf` от root без пароля. Это осознанный компромисс ради TUN без запуска GUI от root; при необходимости замените `ALL` в правиле на конкретного пользователя.

### Если TUN не подключается

- `ioctl TUNSETIFF: operation not permitted` — у бинаря нет `cap_net_admin+ep` или ядро не загрузило модуль `tun`. Проверьте `getcap` и `ls -l /dev/net/tun`.
- `liburl_launcher_linux_plugin.so: cannot open shared object file` — у бинаря с capability остался относительный `RUNPATH=$ORIGIN/lib`. Нужен `patchelf --set-rpath /opt/onebox/lib /opt/onebox/onebox` (пакеты делают это сами).
- `sudo: a password is required` — нет `/etc/sudoers.d/onebox` или пути утилит не совпадают с правилом.
- `nft: command not found` / `resolvectl: command not found` — установите `nftables` и `systemd` (или используйте Proxy-режим).

---

## ❓ FAQ

> Полная версия FAQ доступна в отдельном файле [`faq.md`](faq.md) и на сайте проекта.

**Что такое OneBox и как им пользоваться?**  
VPN-клиент для Android, Linux и Windows на ядре xray-core: VLESS, VMess, Trojan, Shadowsocks, SOCKS и Hysteria2. Установите приложение → добавьте подписку или сервер (ссылкой, QR, файлом или JSON) → выберите сервер → нажмите «Подключиться».

**Как добавить подписку или сервер?**  
Подписка: «Серверы» → «Добавить» → вставьте `https://`-ссылку, отсканируйте QR, выберите файл или JSON/base64. Отдельный сервер: вставьте ссылку `vless://`, `vmess://`, `trojan://`, `ss://`, `socks://` или `hysteria2://`. Дубликаты серверов пропускаются.

**Какой режим выбрать: TUN, Proxy или TUN + Proxy?**  
TUN направляет весь трафик устройства через `onebox0` (на Linux нужны права TUN). Proxy поднимает локальный SOCKS5 на `127.0.0.1:10808` и не требует root — удобен для AppImage и отдельных приложений. TUN + Proxy включает оба режима.

**VPN подключён, но интернет не работает. Что делать?**  
Проверьте срок подписки и лимит трафика, попробуйте другой сервер или режим, проверьте Kill Switch, посмотрите «Настройки → Диагностика → Логи», на Linux проверьте права TUN и наличие `nft`/`resolvectl`, убедитесь, что системные дата и время верны.

**Почему низкая скорость или высокий пинг?**  
Выберите сервер с минимальным пингом, попробуйте другой протокол/сервер рядом, проверьте MTU туннеля, включите или отключите MUX, измените число параллельных соединений и проверьте фрагментацию TLS.

**Почему не открываются отдельные сайты или приложения?**  
Проверьте «Блокировать рекламу» и «Исключённые маршруты», смените тип IP (IPv4/IPv6) или сервер, убедитесь, что сервер не ограничен провайдером/регионом.

**Почему не обновляется подписка или пишет «Не удалось распознать формат»?**  
Ссылка должна начинаться с `https://`; сервер подписки должен быть доступен; некоторым панелям нужен свой `User-Agent`. Для ручного импорта подходят ссылки протоколов, JSON или base64 — проверьте, что строка не обрезана, а JSON валиден.

**Безопасен ли OneBox и хранит ли он логи?**  
OneBox — открытый клиент с исходным кодом на GitHub, без аккаунта и телеметрии. Он не пропускает трафик через свои серверы; журнал хранится локально для диагностики, трафик идёт через выбранный вами VPN-сервер.

**Почему Android закрывает VPN в фоне?**  
Разрешите приложению работу в фоне, отключите оптимизацию батареи, включите «Автоподключение» и «Автозапуск при загрузке». Постоянное уведомление VPN помогает системе не выгружать соединение.

**Как поделиться конфигами или импортировать их с другого устройства?**  
Используйте «Поделиться» (QR и текст) и «Импортировать» (QR камерой, изображение из галереи, файл, буфер обмена), либо экспорт/импорт выбранных конфигов в файл.

**Почему Windows SmartScreen предупреждает о файле?**  
Сборки Windows не подписаны платным сертификатом. Нажмите «Подробнее» → «Выполнить в любом случае»; скачивайте файлы только со страницы Releases официального репозитория.

**Почему ping показывает «—»?**  
Сервер не ответил выбранным методом (GET/HEAD/TCP/ICMP) или превышен тайм-аут. Попробуйте другой метод ping, увеличьте тайм-аут или выберите другой сервер.

**Нужны ли root-права для работы OneBox на Linux?**  
Нет для Proxy-режима и интерфейса. Для TUN/Kill Switch нужен `CAP_NET_ADMIN` и root-доступ к `ip`/`nft`/`resolvectl`/`tee`. В пакетах Arch/Debian/RPM и `.run` от root это настраивается автоматически; для `.run` от пользователя и AppImage — вручную (см. выше).

**Почему нельзя просто запустить всё от root?**  
Можно, но не нужно: GUI и xray получают лишние привилегии. OneBox выдаёт capability только Flutter-бинарю, а сетевые команды выполняет через узкие sudo-обёртки. Сам xray запускается дочерним процессом от того же пользователя и получает готовый TUN-fd как fd 3.

**Права настроятся автоматически, если я скачаю пакет?**  
Да, если это `.deb`, Arch-пакет, `.rpm` или `.run`, запущенный через `sudo`. При установке выполняются `setcap cap_net_admin+ep /opt/onebox/onebox`, создаются `/opt/onebox/privbin/*` и `/etc/sudoers.d/onebox`. Для обычного пользователя `.run` и AppImage — нет.

**Почему xray — отдельный бинарь, а не встроен в приложение?**  
Так проще обновлять ядро xray независимо от Flutter/Go-ядра, а также использовать разные сборки под платформы. OneBox передаёт xray временный JSON-конфиг и (в TUN-режиме) файловый дескриптор туннеля.

**Где хранятся настройки, подписки и логи?**  
В каталоге данных приложения: на Linux — `~/.local/share/com.strela.onebox/data` (`settings.json`, `profiles.json`, `user_config.json`, `logs.log`, кэш `xray/geo*.dat`), на Android — приватный каталог приложения, на Windows — `%APPDATA%` приложения. Данные не отправляются на серверы OneBox.

**Почему при первом подключении скачиваются geoip.dat и geosite.dat?**  
Они не входят в APK/пакеты, чтобы уменьшить размер. Ядро лениво скачивает их с зеркал и кэширует рядом с данными; при отсутствии сети используются правила без geo-списков.

**Как отключить анимации?**  
«Настройки» → «Внешний вид» → «Анимации». Переключатель сохраняется в `settings.json` и отключает анимации пузырей, кнопки подключения, вкладок, карточек и индикаторов.

**Почему в нижнем меню три пузыря и свечение?**  
Это навигация по трём вкладкам: у невыбранной вкладки контурная иконка, у выбранной — закрашенная и раскрытая пилюля с подписью. Фоновых пузырей и орбит вокруг кнопки подключения нет.

**Как работает ping через Proxy?**  
Для проверки задержки ядро временно поднимает отдельный xray с локальным SOCKS-inbound на свободном порту и делает HTTP/TCP-запрос через него; после проверки процесс и временный конфиг удаляются.

**Что делает Kill Switch на Linux?**  
Создаёт nftables-таблицу `inet onebox` с политикой `drop` для output, разрешая только loopback, трафик через `onebox0`, established/related соединения и адрес VPN-сервера. При отключении таблица удаляется.

**Почему у `.deb`/Arch/RPM нет проблем с `liburl_launcher_linux_plugin.so`, а у ручной сборки бывают?**  
Flutter ставит `RUNPATH=$ORIGIN/lib`. Когда на бинарь добавляется file capability, ядро включает secure-execution mode, и ld.so перестаёт искать библиотеки по `$ORIGIN`. Пакеты прописывают абсолютный `RUNPATH=/opt/onebox/lib` через `patchelf`.

**Как удалить OneBox?**  
Пакетным менеджером (`sudo pacman -R onebox`, `sudo apt remove onebox`, `sudo dnf remove onebox`) либо для `.run` — `onebox-uninstall` (или `./OneBox-...run --uninstall`). Пакеты и `.run` удаляют `/etc/sudoers.d/onebox`; данные пользователя при удалении пакета не затрагиваются.

**Приложение собирает статистику или требует аккаунт?**  
Нет. Аккаунта, рекламы, аналитики и телеметрии нет; сетевые запросы идут только к выбранным подпискам/серверам и зеркалам geo-файлов.

---

# 🛠 Для разработчиков

## Технологии

- **Go 1.27** — ядро `core/` (`libonebox_core.so` / `onebox_core.dll`, C-shared), вся бизнес-логика, VPN/TUN, подписки, ping, журнал
- **Flutter 3.50 / Dart 3.14** — кроссплатформенный UI (`app/`), дизайн-кит SUI (`app/packages/sui`)
- **FFI (C ABI)** — Flutter вызывает `onebox_start`, `onebox_call`, `onebox_stop`, `onebox_poll_event`; события идут через `NativeCallable.listener`-сигнал и очередь в Go; RPC-вызовы выполняются в `Isolate.run`, чтобы не блокировать UI
- **Отдельный бинарь xray** — `github.com/xtls/xray-core v1.260327.1-0.20261109052709-676eaf66f8f0` собирается из модуля `xray/` (`xray` / `xray.exe` / `libonebox_xray.so`) и запускается дочерним процессом (`xray run -c <config>`); TUN-fd передаётся как fd 3 (`xray.tun.fd=3`), geo-ассеты — через `xray.location.asset`
- **Android**: тонкий Kotlin `VpnService` + `CoreBridge` (JNI для boot-автозапуска); `libonebox_core.so` и `libonebox_xray.so` лежат в APK как `lib/<abi>/…`
- **Linux/Windows**: `libonebox_core.so` / `onebox_core.dll` и `xray[.exe]` лежат рядом с Flutter-приложением
- **Linux-упаковка**: бинарь Flutter-приложения получает `CAP_NET_ADMIN` и абсолютный `RUNPATH`; сетевые утилиты вызываются через `/opt/onebox/privbin/*` и `/etc/sudoers.d/onebox`; формат пакетов — `.pkg.tar.zst` (Arch), `.deb`, `.rpm`, `.run` и AppImage

## 🧱 Архитектура

```
app/                  Flutter UI (Android, Linux, Windows)
 ├── lib/             экраны, AppState, CoreClient, модели, i18n
 ├── packages/sui/    дизайн-кит StrelaTech/SUI
 └── android/         MainActivity, OneBoxVpnService, BootReceiver, CoreBridge

core/                 Go-модуль onebox/core (C-shared библиотека)
 ├── cmd/onebox-ffi/  C ABI (onebox_*), JNI-обёртка для Android
 └── internal/
     ├── rpc/         JSON-RPC диспетчер методов сервиса
     ├── service/     бизнес-логика: подписки, серверы, connect, Kill Switch, ping
     ├── store/       JSON-хранилище (settings.json, profiles.json, user_config.json)
     ├── model/       доменные модели и настройки
     ├── parse/       разбор ссылок, подписок, заголовков, JSON-конфигов
     ├── xraycfg/     генерация конфигурации xray-core
     ├── engine/      запуск внешнего процесса xray, ping через SOCKS5, трафик, geo
     ├── vpn/         платформенный TUN: Android (SCM_RIGHTS), Linux, Windows
     └── logx/        файловый журнал с ротацией

xray/                 Go-модуль onebox/xray (только сборка внешнего бинаря xray)
```

### Взаимодействие UI и ядра

1. Flutter открывает C-shared библиотеку (`libonebox_core.so` / `onebox_core.dll`; на Android — из `nativeLibraryDir`) через `dart:ffi`.
2. `CoreClient` вызывает `onebox_start(dataDir, tunSocket, xrayBin)`; Go-ядро поднимает сервис, диспетчер RPC и планировщик подписок.
3. Методы вызываются через `onebox_call(method, paramsJson)` (в `Isolate.run`, с мьютексом в Go): `app.info`, `state.get`, `settings.update`, `subscriptions.*`, `servers.*`, `ping.*`, `vpn.connect/disconnect/killSwitch`, `logs.*`, `app.reset`.
4. Go-ядро пушит события `status`, `ping`, `settings`, `subscriptions`, `userConfig`, `traffic` в очередь и сигналит Dart через `NativeCallable.listener`; Flutter забирает их `onebox_poll_event()` и обновляет `AppState`.
5. Подключение/отключение xray выполняется через дочерний процесс `xray run -c <temp-config>`; при остановке процесс завершается, временный конфиг удаляется. Ping via Proxy поднимает временный xray с локальным SOCKS-inbound на свободном порту и ходит через SOCKS5.

### Linux TUN и маршрутизация

`vpn_linux.go` открывает `/dev/net/tun` (`IFF_TUN | IFF_NO_PI`), включает неблокирующий режим и отдаёт fd дочернему xray как fd 3 (`xray.tun.fd=3`). Затем ядро настраивает сеть:

1. `ip link set onebox0 mtu <MTU> up`, адреса `172.19.0.1/32` и `fd00::1/128`.
2. Таблица маршрутизации `100` с default-маршрутом через `onebox0` и правило `ip rule priority 100 lookup 100`.
3. Правила `priority 50` в `main` для адреса VPN-сервера и исключённых CIDR — чтобы соединение с сервером и локальные сети не уходили в туннель.
4. DNS через туннель: `resolvectl dns onebox0 1.1.1.1 8.8.8.8` и `domain ~.`, а если `systemd-resolved`/`resolvectl` недоступны — резервная запись `1.1.1.1` и `8.8.8.8` в `/etc/resolv.conf` с сохранением и восстановлением исходного файла при отключении.
5. Kill Switch: nftables-таблица `inet onebox`, hook `output`, policy `drop`, исключения для `lo`, `onebox0`, established/related и адреса сервера.

При закрытии сессии правила, маршруты, DNS и интерфейс удаляются. При аварийном завершении процесса могут остаться правила `ip rule`/таблица `100` — их можно удалить вручную (`sudo ip rule del priority 100 lookup 100`).

### Android VPN

`OneBoxVpnService` только создаёт `tun` через `Builder.establish()`, отдаёт fd через `LocalSocket`/`SCM_RIGHTS` на Unix-сокет `<filesDir>/tun.sock` и закрывает свою копию. Go-ядро принимает fd, дублирует его для дочернего процесса xray (fd 3 + `xray.tun.fd=3`) и реализует Kill Switch (удержание tun с дропом пакетов). Трафик самого приложения выведен из туннеля через `addDisallowedApplication(packageName)`.

Автозапуск после загрузки устройства обрабатывает `BootReceiver`: при `autoConnectOnBoot` или `killSwitch` он поднимает foreground-сервис, который через JNI `CoreBridge.start(..., autoStart=true)` запускает Go-ядро и `svc.AutoStart()`; ядро само читает сохранённые настройки и профиль. На Linux при включённом автозапуске (или Kill Switch) создаётся `~/.config/autostart/onebox.desktop`, на Windows — значение `OneBox` в `HKCU\Software\Microsoft\Windows\CurrentVersion\Run`; при запуске приложение подключается, если включены «Автоподключение»/«Автозапуск при загрузке» и есть профиль, либо включает Kill Switch.

### Данные

Всё состояние хранится JSON-файлами в каталоге приложения (`<appSupport>/data`): `settings.json`, `profiles.json`, `user_config.json`, журнал `logs/`. Старые `SharedPreferences` не используются.

## 📋 Требования

| Инструмент | Версия |
|------------|--------|
| Go | 1.27+ |
| Flutter | 3.50+ (Dart 3.14+) |
| JDK | 17+ (для Android-сборки) |
| Android SDK | `platforms;android-36` (или `flutter.compileSdkVersion`), NDK `28.2+` (нужен для `cgo` при сборке `android/arm` и `android/amd64`) |
| CMake / Ninja / GTK3 dev | для Linux-сборки Flutter |

## 🏗 Сборка из исходников

### Ядро и тесты

```bash
cd core
go test ./...
go build -buildmode=c-shared -trimpath \
  -ldflags='-checklinkname=0 -s -w' -o libonebox_core.so ./cmd/onebox-ffi

cd ../xray
go build -trimpath -ldflags='-checklinkname=0 -s -w' \
  -o xray github.com/xtls/xray-core/main
```

Кросс-сборка:

```bash
# Linux x64: libonebox_core.so + xray
(cd core && GOOS=linux GOARCH=amd64 CGO_ENABLED=1 go build -buildmode=c-shared \
  -trimpath -ldflags='-checklinkname=0 -s -w' -o ../build/libonebox_core.so ./cmd/onebox-ffi)
(cd xray && GOOS=linux GOARCH=amd64 CGO_ENABLED=0 go build -trimpath \
  -ldflags='-checklinkname=0 -s -w' -o ../build/xray github.com/xtls/xray-core/main)

# Windows x64: onebox_core.dll (нужен mingw-w64) + xray.exe
(cd core && GOOS=windows GOARCH=amd64 CGO_ENABLED=1 CC=x86_64-w64-mingw32-gcc \
  go build -buildmode=c-shared -trimpath -ldflags='-checklinkname=0 -s -w' \
  -o ../build/onebox_core.dll ./cmd/onebox-ffi)
(cd xray && GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath \
  -ldflags='-checklinkname=0 -s -w' -o ../build/xray.exe github.com/xtls/xray-core/main)
```

Флаг `-checklinkname=0` обязателен из-за зависимости `github.com/wlynxg/anet` внутри xray-core.

### Android

Gradle-задача `buildGoCore` автоматически собирает под `arm64-v8a`, `armeabi-v7a` и `x86_64` библиотеку `libonebox_core.so` (c-shared, NDK clang) и отдельный бинарь `libonebox_xray.so` и кладёт их в APK.

```bash
cd app
flutter pub get
flutter test
flutter analyze
flutter build apk --debug
flutter build apk --release      # подписанный релиз, если задан keystore.properties
```

`flutter build apk --release` с `splits.abi` в `app/android/app/build.gradle.kts` создаёт APK по ABI и универсальный. Для подписи положите `keystore.properties` в корень репозитория:

```properties
storeFile=onebox-release.jks
storePassword=...
keyAlias=onebox
keyPassword=...
```

### Linux

```bash
cd app && flutter build linux --release
# Готовый bundle: app/build/linux/x64/release/bundle/
# Скрипты сами кладут рядом libonebox_core.so и xray:
./scripts/build-appimage.sh         # dist/OneBox-<версия>-x86_64.AppImage
./scripts/build-linux-installers.sh # .run + Arch + Debian + RPM
```

Для упаковки нужны `patchelf`, `rpmbuild` (пакет `rpm-tools` в Arch, `rpm` в Debian/Ubuntu) и `zstd`. Скрипт патчит `RUNPATH` в копиях бинаря для системных пакетов и добавляет sudo-обёртки и `sudoers`-правило.

Для сборки задайте `FLUTTER_BIN=/path/to/flutter`, если Flutter не в `PATH`.

### Windows

```powershell
cd app
flutter build windows --release
cd ..
bash scripts/build-windows-exe.sh   # OneBox-windows-x64.zip (кладёт onebox_core.dll, xray.exe и wintun.dll)
bash scripts/build-windows-setup.sh # OneBox-<версия>-setup.exe
```

`build-windows-exe.sh` ожидает готовый Flutter bundle в `app/build/windows/x64/runner/Release` (или путь в `FLUTTER_WINDOWS_BUNDLE`), а также mingw-w64 (`x86_64-w64-mingw32-gcc` или `MINGW_CC`) для сборки `onebox_core.dll`. Запуск приложения требует прав администратора — это задано манифестом Windows-раннера (`requireAdministrator`), как и раньше требовал лаунчер. Для `wintun.dll` выполните один раз `./scripts/fetch-wintun.sh`.

## 📦 Артефакты релиза

- Android APK (`arm64-v8a`, `armeabi-v7a`, `x86_64`, `universal`)
- Linux: AppImage, универсальный `.run`, `.deb`, пакет Arch, RPM
- Windows: установщик `setup.exe` и портативный zip

## 🧪 Тесты

```bash
cd core && go test ./...
cd app && flutter test
cd app && flutter analyze
```

## 📦 Релизы

### Нумерация версий

Версия состоит из трёх чисел — `год.мажор.патч` (например, `26.1.6`):

| Часть | Что означает | Пример |
|-------|--------------|--------|
| **год** | Год релизной линейки, две последние цифры. | `26` — 2026 год |
| **мажор** | Крупное обновление внутри года. | `26.1.0` |
| **патч** | Исправления поверх текущего мажора. | `26.1.6` |

`versionCode` вычисляется как `год * 10000 + мажор * 100 + патч` (`26.1.6` → `260106`) и задаётся в `app/pubspec.yaml` вместе с `versionName`.

### Локальный релиз

1. Обновите версию в `app/pubspec.yaml` и `core/internal/rpc/rpc.go` (`AppVersion`).
2. Соберите приложения и установщики:
   ```bash
   cd core && go test ./...
   cd ../app && flutter test && flutter analyze && flutter build apk --release
   flutter build linux --release
   cd .. && ./scripts/build-appimage.sh && ./scripts/build-linux-installers.sh
   ```
3. На Windows (или с готовым bundle) соберите `scripts/build-windows-exe.sh` и `scripts/build-windows-setup.sh`.
4. Скопируйте артефакты в `dist/` и снимите `SHA256SUMS.txt`:
   ```bash
   cd dist && sha256sum OneBox-* onebox-* > SHA256SUMS.txt
   ```
5. Поставьте тег `v<версия>` и отправьте его в репозиторий.

## 🚀 CI/CD (GitHub Actions)

- `ci.yml` — на push в `dev`, pull request и ручной запуск (`workflow_dispatch`): `go test ./...`, `flutter test`, `flutter analyze` и сборка всех пакетов — Android APK (`arm64-v8a`, `armeabi-v7a`, `x86_64`, `universal`), Linux (AppImage, `.run`, `.deb`, Arch, RPM) и Windows (`setup.exe`, портативный zip, `OneBox.exe`). Артефакты загружаются в раздел Actions.
- `release.yml` — по тегу собирает Android APK, Linux AppImage/`.run`/`.deb`/Arch/RPM и Windows-сборку, публикует GitHub Release с контрольными суммами. В job `android-linux` устанавливаются `patchelf` и `rpm`, после сборки в релиз копируются `OneBox-<версия>-1.x86_64.rpm` и остальные Linux-пакеты.

## 🔐 Секреты релиза

Для подписанного Android-релиза задайте в **Settings → Secrets and variables → Actions**:

| Секрет | Источник | Описание |
|--------|----------|----------|
| `KEYSTORE_BASE64` | `base64 -w0 onebox-release.jks` | Base64-кодированный keystore |
| `KEYSTORE_PASSWORD` | `keystore.properties` | `storePassword` |
| `KEY_ALIAS` | `keystore.properties` | `keyAlias` |
| `KEY_PASSWORD` | `keystore.properties` | `keyPassword` |
