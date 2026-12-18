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

[Возможности](#-возможности) · [Быстрый старт](#-быстрый-старт) · [Скачать](#-скачать) · [Сборка](#-сборка-из-исходников) · [Архитектура](#-архитектура) · [Релизы](#-релизы)

</div>

---

OneBox — клиент для Android, Linux и Windows, работающий поверх [xray-core](https://github.com/XTLS/Xray-core). Вставьте ссылку на подписку или отсканируйте QR-код — приложение загрузит список серверов, покажет срок действия и остаток трафика, проверит задержку и подключится в одно нажатие.

Приложение не требует аккаунта, не содержит рекламы и аналитики. Подписки и настройки хранятся только на устройстве. Код распространяется по лицензии [GPL-3.0](LICENSE/GPL-3.0.txt).

## ✨ Возможности

### 📡 Подписки и серверы

- **Импорт в любом виде** — ссылка `https://`, QR-код, вставка из буфера или ручной ввод. Формат определяется автоматически.
- **Отдельный профиль для каждой URL-подписки** — повторная вставка того же URL обновляет её, а не создаёт дубль.
- **Ручной импорт без подписки** — ссылки `vless://`, `vmess://`, `trojan://`, `ss://`, `socks://`, `hy2://`, `freedom://`, списки ссылок, Base64-подписки и готовые JSON-конфиги xray-core складываются в профиль «Серверы».
- **Метаданные из заголовков** — название, описание, дата окончания, потраченный трафик и лимит (`Profile-Title`, `Announce`, `Subscription-Userinfo`).
- **Несколько подписок** — переключение между профилями, удаление отдельных серверов, сортировка по порядку в подписке, пингу или имени.
- **Автообновление** — по расписанию от 30 минут до 24 часов либо только вручную; при запуске URL-подписки обновляются автоматически.
- **Свой User-Agent** — для провайдеров, которые различают клиентов по заголовку запроса.
- **Проверка задержки** — отдельный сервер или все сразу; методы via Proxy GET/HEAD, TCP и ICMP, настраиваемый тайм-аут и URL пробы.
- **Только `https://`** — незащищённые подписки с учётными данными отклоняются.

### 🔌 Подключение

- **Три платформы** — Android (`VpnService`), Linux (`/dev/net/tun` + policy routing/nftables) и Windows (Wintun + PowerShell/Windows Firewall).
- **Три режима** — `TUN` (весь трафик через туннель), `Proxy` (локальный SOCKS на `127.0.0.1:10808`) и `TUN + Proxy` (оба сразу).
- **Одно нажатие** — подключение и отключение с главного экрана, постоянное уведомление о статусе на Android.
- **Статистика сессии** — время подключения и живой счётчик отправленного и полученного трафика.
- **Kill Switch** — блокировка интернета, пока VPN не подключён.
- **Автоподключение** — при запуске приложения и после перезагрузки устройства (если разрешение уже выдано).
- **Блокировка рекламы** — рекламные и трекинговые домены уходят в `blackhole`; отключается в настройках.

### ⚙️ Настройка сети

- **MTU и тип IP** — ручной MTU туннеля, предпочтение IPv4/IPv6 или автоматический выбор.
- **Фрагментация TLS** — обход блокировок по сигнатурам пакетов: набор пакетов, длина и интервал фрагментов.
- **MUX** — мультиплексирование соединений с лимитами TCP и XUDP.
- **Расширенные параметры** — тайм-аут простоя, лимиты соединений, исключённые из туннеля IP-диапазоны (CIDR).
- **GeoIP/GeoSite** — `geoip.dat` и `geosite.dat` не входят в APK: они лениво скачиваются с зеркал при первом подключении и кэшируются в приватном каталоге приложения.

### 🎨 Интерфейс

- **Flutter + дизайн-кит SUI** — единый интерфейс для Android, Linux и Windows; исходники SUI лежат в `app/packages/sui`.
- **Плавающие пузыри и анимации** — живой фон из пузырей, нижнее меню из парящих пузырей-вкладок с выбранной вкладкой-пилюлей, орбиты и вспышка вокруг кнопки подключения, плавная смена вкладок и статусов.
- **Пять тем** — системная, светлая, тёмная, зелёная и AMOLED-чёрная.
- **Четыре языка** — русский, английский, персидский и китайский; режим «Авто» следует системной локали.
- **Четыре размера текста** — от мелкого до очень крупного.
- **Диагностика** — журнал с поиском, настраиваемым сроком хранения (от 1 дня до бессрочно), экспортом и очисткой.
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

1. **Установите приложение.** На Android скачайте APK со [страницы Releases](https://github.com/StrelaTech/onebox/releases). На Linux используйте AppImage, `.run`, `.deb` или пакет Arch. На Windows — `setup.exe` или zip-архив.
2. **Добавьте подписку.** Откройте вкладку **«Серверы»** → **«Добавить»** и вставьте ссылку от провайдера, отсканируйте QR-код или вставьте данные из буфера. Если подписки нет, подойдёт отдельная ссылка на сервер, Base64-строка или JSON-конфиг.
3. **Проверьте сервер.** Нажмите кнопку ping рядом с сервером или «Проверить все», чтобы выбрать самый быстрый.
4. **Подключитесь.** На вкладке **«Главная»** нажмите «Подключиться». На Android подтвердите системный запрос на создание VPN-соединения. На Linux могут понадобиться права root/`CAP_NET_ADMIN` и утилиты `ip`, `nft`, `resolvectl`; на Windows приложение запрашивает права администратора.
5. **Настройте под себя.** Во вкладке **«Настройки»** доступны тема, язык, размер текста, режим подключения, Kill Switch, автозапуск, параметры сети и подписок.

## 📥 Скачать

Актуальная версия и все файлы — на [странице Releases](https://github.com/StrelaTech/onebox/releases). Номер версии задаётся в [`app/pubspec.yaml`](app/pubspec.yaml) (`version`) и в Go-ядре (`core/cmd/onebox-core/main.go`).

| Файл | Описание |
|------|----------|
| `OneBox-<версия>-arm64-v8a.apk` | Android ARM64 (основные устройства) |
| `OneBox-<версия>-armeabi-v7a.apk` | Android 32-битный ARM |
| `OneBox-<версия>-x86_64.apk` | Android x86_64 (эмуляторы) |
| `OneBox-<версия>-universal.apk` | Универсальный APK со всеми тремя ABI |
| `OneBox-<версия>-x86_64.AppImage` | Linux x86_64 одним файлом |
| `OneBox-<версия>-linux-installer.run` | Установщик Linux без root (в `~/.local`) |
| `OneBox-<версия>-amd64.deb` | Пакет Debian/Ubuntu |
| `onebox-<версия>-1-x86_64.pkg.tar.zst` | Пакет Arch Linux |
| `OneBox-<версия>-setup.exe` | Установщик Windows x64 |
| `OneBox-windows-x64.zip` | Портативная сборка Windows x64 |
| `SHA256SUMS.txt` | Контрольные суммы всех файлов релиза |

Перед установкой сверьте файлы с контрольными суммами:

```bash
sha256sum -c SHA256SUMS.txt
```

---

# 🛠 Для разработчиков

## Технологии

- **Go 1.27** — ядро `onebox-core` (`core/`) со встроенным xray-core, вся бизнес-логика, VPN/TUN, подписки, ping, журнал
- **Flutter 3.50 / Dart 3.14** — кроссплатформенный UI (`app/`), дизайн-кит SUI (`app/packages/sui`)
- **JSON-RPC поверх WebSocket** на loopback `127.0.0.1:<port>`; порт и токен демон печатает JSON-строкой в stdout при старте
- **Android**: тонкий Kotlin `VpnService` + `MethodChannel`; Go-бинарь упакован в APK как `lib/<abi>/libonebox_core.so` и запускается как отдельный процесс
- **Linux/Windows**: Go-бинарь `onebox-core[.exe]` лежит рядом с Flutter-приложением и запускается как дочерний процесс

## 🧱 Архитектура

```
app/                  Flutter UI (Android, Linux, Windows)
 ├── lib/             экраны, AppState, CoreClient, модели, i18n
 ├── packages/sui/    дизайн-кит StrelaTech/SUI
 └── android/         MainActivity, OneBoxVpnService, BootReceiver, CoreProcess

core/                 Go-модуль onebox/core
 ├── cmd/onebox-core/ точка входа демона (handshake в stdout)
 └── internal/
     ├── server/      WebSocket JSON-RPC сервер и события
     ├── service/     бизнес-логика: подписки, серверы, connect, Kill Switch, ping
     ├── store/       JSON-хранилище (settings.json, profiles.json, user_config.json)
     ├── model/       доменные модели и настройки
     ├── parse/       разбор ссылок, подписок, заголовков, JSON-конфигов
     ├── xraycfg/     генерация конфигурации xray-core
     ├── engine/      запуск встроенного xray-core, ping, трафик
     ├── vpn/         платформенный TUN: Android (SCM_RIGHTS), Linux, Windows
     └── logx/        файловый журнал с ротацией
```

### Взаимодействие UI и ядра

1. Flutter запускает `onebox-core` (на Android — через `MethodChannel` из `nativeLibraryDir`; на десктопе — как дочерний процесс).
2. Демон печатает в stdout JSON `{"port": ..., "token": ..., "version": ...}` и слушает WebSocket на `127.0.0.1`.
3. Flutter подключается к `ws://127.0.0.1:<port>/ws?token=<token>` и вызывает RPC: `app.info`, `state.get`, `settings.update`, `subscriptions.*`, `servers.*`, `ping.*`, `vpn.connect/disconnect/killSwitch`, `logs.*`, `app.reset`.
4. Ядро шлёт события `status`, `ping`, `settings`, `subscriptions`, `userConfig`, `traffic`; Flutter обновляет `AppState`.

### Android VPN

`OneBoxVpnService` только создаёт `tun` через `Builder.establish()`, отдаёт fd через `LocalSocket`/`SCM_RIGHTS` на Unix-сокет `<filesDir>/tun.sock` и закрывает свою копию. Go-ядро принимает fd, поднимает xray-core в процессе и реализует Kill Switch (удержание tun с дропом пакетов). Трафик самого приложения выведен из туннеля через `addDisallowedApplication(packageName)`.

Автозапуск после загрузки устройства обрабатывает `BootReceiver`: при `autoConnectOnBoot` или `killSwitch` он поднимает foreground-сервис, который запускает `onebox-core --autostart`; ядро само читает сохранённые настройки и профиль.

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
go build ./cmd/onebox-core
```

Кросс-сборка демона:

```bash
# Linux x64
GOOS=linux GOARCH=amd64 CGO_ENABLED=0 go build -trimpath \
  -ldflags='-checklinkname=0 -s -w' -o onebox-core ./cmd/onebox-core

# Windows x64
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath \
  -ldflags='-checklinkname=0 -s -w' -o onebox-core.exe ./cmd/onebox-core
```

Флаг `-checklinkname=0` обязателен из-за зависимости `github.com/wlynxg/anet` внутри xray-core.

### Android

Gradle-задача `buildGoCore` автоматически собирает `libonebox_core.so` под `arm64-v8a`, `armeabi-v7a` и `x86_64` с помощью NDK (`CC` для cgo) и кладёт их в APK.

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
# Скрипты сами кладут рядом Go-бинарь onebox-core:
./scripts/build-appimage.sh         # dist/OneBox-<версия>-x86_64.AppImage
./scripts/build-linux-installers.sh # .run + Arch + Debian
```

Для сборки задайте `FLUTTER_BIN=/path/to/flutter`, если Flutter не в `PATH`.

### Windows

```powershell
cd app
flutter build windows --release
cd ..
bash scripts/build-windows-exe.sh   # OneBox-windows-x64.zip (кладёт onebox-core.exe и wintun.dll)
bash scripts/build-windows-setup.sh # OneBox-<версия>-setup.exe
```

`build-windows-exe.sh` ожидает готовый Flutter bundle в `app/build/windows/x64/runner/Release` (или путь в `FLUTTER_WINDOWS_BUNDLE`). Запуск приложения требует прав администратора — это задано манифестом Windows-раннера (`requireAdministrator`), как и раньше требовал лаунчер. Для `wintun.dll` выполните один раз `./scripts/fetch-wintun.sh`.

## 📦 Артефакты релиза

- Android APK (`arm64-v8a`, `armeabi-v7a`, `x86_64`, `universal`)
- Linux: AppImage, универсальный `.run`, `.deb`, пакет Arch
- Windows: установщик `setup.exe` и портативный zip

## 🧪 Тесты

```bash
cd core && go test ./...
cd app && flutter test
cd app && flutter analyze
```

## 📦 Релизы

### Нумерация версий

Версия состоит из трёх чисел — `год.мажор.патч` (например, `26.1.1`):

| Часть | Что означает | Пример |
|-------|--------------|--------|
| **год** | Год релизной линейки, две последние цифры. | `26` — 2026 год |
| **мажор** | Крупное обновление внутри года. | `26.1.0` |
| **патч** | Исправления поверх текущего мажора. | `26.1.1` |

`versionCode` вычисляется как `год * 10000 + мажор * 100 + патч` (`26.1.1` → `260101`) и задаётся в `app/pubspec.yaml` вместе с `versionName`.

### Локальный релиз

1. Обновите версию в `app/pubspec.yaml` и `core/cmd/onebox-core/main.go` (`version`, `appVersion` в `server.go`).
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

- `ci.yml` — `go test ./...`, `flutter test`, `flutter analyze` и сборка Android APK на push в `main`.
- `release.yml` — по тегу собирает Android APK, Linux AppImage/`.run`/пакеты и Windows-сборку, публикует GitHub Release с контрольными суммами.

## 🔐 Секреты релиза

Для подписанного Android-релиза задайте в **Settings → Secrets and variables → Actions**:

| Секрет | Источник | Описание |
|--------|----------|----------|
| `KEYSTORE_BASE64` | `base64 -w0 onebox-release.jks` | Base64-кодированный keystore |
| `KEYSTORE_PASSWORD` | `keystore.properties` | `storePassword` |
| `KEY_ALIAS` | `keystore.properties` | `keyAlias` |
| `KEY_PASSWORD` | `keystore.properties` | `keyPassword` |
