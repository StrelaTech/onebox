<div align="center">

# OneBox

**Свободный VPN-клиент для Android на xray-core: подписки, серверы и подключение в одном приложении.**

[![License: GPL-3.0](https://img.shields.io/badge/License-GPL--3.0-blue.svg)](LICENSE/GPL-3.0.txt)
![Android 7.0+](https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white)
![Kotlin](https://img.shields.io/badge/Kotlin-2.3-7F52FF?logo=kotlin&logoColor=white)
![Jetpack Compose](https://img.shields.io/badge/Jetpack%20Compose-2026.02-4285F4?logo=jetpackcompose&logoColor=white)
![Version](https://img.shields.io/github/v/release/StrelaTech/onebox?label=Version&color=orange)

[Возможности](#-возможности) · [Быстрый старт](#-быстрый-старт) · [Скачать](#-скачать) · [Сборка](#-сборка-из-исходников) · [Архитектура](#-архитектура) · [Релизы](#-релизы)

</div>

---

OneBox — клиент для Android, работающий поверх [xray-core](https://github.com/XTLS/Xray-core). Вставьте ссылку на подписку или отсканируйте QR-код — приложение загрузит список серверов, покажет срок действия и остаток трафика, проверит задержку и подключится в одно нажатие.

Приложение не требует аккаунта, не содержит рекламы и аналитики. Подписки и настройки хранятся только на устройстве. Код распространяется по лицензии [GPL-3.0](LICENSE/GPL-3.0.txt).

## ✨ Возможности

### 📡 Подписки и серверы

- **Импорт в любом виде** — ссылка `https://`, QR-код, вставка из буфера или ручной ввод. Формат определяется автоматически.
- **Отдельный профиль для каждой URL-подписки** — повторная вставка того же URL обновляет её, а не создаёт дубль.
- **Ручной импорт без подписки** — ссылки `vless://`, `vmess://`, `trojan://`, `ss://`, `socks://`, `hy2://`, `freedom://`, списки ссылок, Base64-подписки и готовые JSON-конфиги xray-core складываются в профиль «Серверы».
- **Метаданные из заголовков** — название, описание, дата окончания, потраченный трафик и лимит (`Profile-Title`, `Announce`, `Subscription-Userinfo`).
- **Несколько подписок** — переключение между профилями, удаление отдельных серверов, сортировка по порядку в подписке, пингу или имени.
- **Автообновление** — по расписанию от 30 минут до 24 часов либо только вручную.
- **Свой User-Agent** — для провайдеров, которые различают клиентов по заголовку запроса.
- **Проверка задержки** — отдельный сервер или все сразу; методы via Proxy GET/HEAD, TCP и ICMP, настраиваемый тайм-аут и URL пробы.
- **Только `https://`** — незащищённые подписки с учётными данными отклоняются.

### 🔌 Подключение

- **Системный `VpnService`** — трафик идёт через `tun`-интерфейс, VPN работает для всех приложений.
- **Три режима** — `TUN` (весь трафик через туннель), `Proxy` (локальный SOCKS на `127.0.0.1:10808`) и `TUN + Proxy` (оба сразу).
- **Одно нажатие** — подключение и отключение с главного экрана, постоянное уведомление о статусе.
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

- **Jetpack Compose** — собственный дизайн-кит [StrelaTech/SUI](https://github.com/StrelaTech/SUI), встроенный в репозиторий исходниками (`:sui`), без Material Design.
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

1. **Установите APK.** Скачайте последний файл `OneBox-*.apk` со [страницы Releases](https://github.com/StrelaTech/onebox/releases). Потребуется разрешение «Установить из неизвестных источников». Минимальная версия — Android 7.0 (API 24).
2. **Добавьте подписку.** Откройте вкладку **«Серверы»** → **«Добавить»** и вставьте ссылку от провайдера, отсканируйте QR-код или вставьте данные из буфера. Если подписки нет, подойдёт отдельная ссылка на сервер, Base64-строка или JSON-конфиг.
3. **Проверьте сервер.** Нажмите кнопку ping рядом с сервером или «Проверить все», чтобы выбрать самый быстрый.
4. **Подключитесь.** На вкладке **«Главная»** нажмите «Подключиться» и подтвердите системный запрос на создание VPN-соединения. Это стандартный диалог Android; без вашего согласия приложение не создаёт туннель.
5. **Настройте под себя.** Во вкладке **«Настройки»** доступны тема, язык, размер текста, режим подключения, Kill Switch, автозапуск, параметры сети и подписок.

## 📥 Скачать

Актуальная версия и все файлы — на [странице Releases](https://github.com/StrelaTech/onebox/releases). Номер версии задаётся в [`app/build.gradle.kts`](app/build.gradle.kts) (`versionName` / `versionCode`).

| Файл | Описание |
|------|----------|
| `OneBox-<версия>-arm64-v8a.apk` | Для современных устройств (ARM64), внутри только своё ядро xray — ~35 МБ |
| `OneBox-<версия>-armeabi-v7a.apk` | Для старых 32-битных ARM-устройств — ~34 МБ |
| `OneBox-<версия>-x86_64.apk` | Для эмуляторов — ~37 МБ |
| `OneBox-<версия>-universal.apk` | Универсальный APK со всеми тремя ядрами — ~101 МБ |
| `OneBox-<версия>.aab` | Android App Bundle для магазинов (собирается локально) |
| `mapping-<версия>.txt` | Карта обфускации R8 для разбора крашей |
| `SHA256SUMS.txt` | Контрольные суммы всех файлов релиза |

Если не знаете архитектуру телефона — берите `arm64-v8a` (подходит почти всем устройствам после 2016 года) или `universal`. Перед установкой сверьте APK с `SHA256SUMS.txt`:

```bash
sha256sum -c SHA256SUMS.txt
```

---

# 🛠 Для разработчиков

## Технологии

- **Kotlin 2.3.20**, **Jetpack Compose** (Compose BOM 2026.02.01 + собственный дизайн-кит SUI)
- **AGP 9.4.1**, **Gradle 9.6.0**, **JDK 25** для сборки
- **xray-core v26.11.9** через Go-обёртку и `gomobile bind`
- **OkHttp** для загрузки подписок
- **WorkManager** для периодического обновления подписок
- **ZXing Embedded** для сканирования QR-кодов
- **Robolectric + JUnit 4** для unit-тестов парсинга и сборки конфига

## 🧱 Архитектура

Проект разделён на модули. UI не знает о конкретном VPN-ядре: он общается только с прослойкой `:api`, а ядра реализуют её SPI и регистрируются при старте приложения.

```
app
 ├── sui
 ├── ui ──────────────► api ◄────────── engines/xray
 │                       ▲                    │
 │                       │                    └── xray.aar (gomobile)
 ├── data ───────────────┤
 │   ├── core-model      │
 │   ├── core-parsing    │
 │   ├── core-i18n       │
 │   └── core-log        │
 ├── engine ─────────────┘
 │   ├── engines/xray
 │   └── android-vpn
 ├── android-vpn ───────► api
 ├── linux-vpn ─────────► api ◄──── xray-desktop ◄──── xray-config
 └── windows-vpn ───────► api
```

| Модуль | Тип | Назначение |
|--------|-----|------------|
| `:app` | application | Точка входа (`OneBoxApplication`, `MainActivity`), манифест, иконки, автозапуск, периодическое обновление подписок |
| `:ui` | Android library | Compose-интерфейс: экраны, компоненты, мост между SUI и `:core-i18n` |
| `:sui` | KMP library (Android + JVM) | Дизайн-кит StrelaTech/SUI (Compose Multiplatform), встроенный исходниками из upstream-модуля `kit`; общий для Android- и десктопного UI |
| `:api` | KMP library (Android + JVM) | Прослойка UI ↔ ядро: `VpnConnector`, SPI (`VpnCore`, `ProfileSource`, `VpnServiceBridge`, `TunDevice`), состояния (`VpnStatus`, `PingState`, `VpnTraffic`), сетевые настройки |
| `:core-model` | KMP library (Android + JVM) | Доменные модели `Server`, `Subscription`, `SubscriptionMeta` — общие для Android и десктопа |
| `:core-parsing` | Android library | Разбор ссылок, подписок, Base64, заголовков и JSON-конфигов |
| `:core-i18n` | JVM library | Тексты интерфейса на русском, английском, персидском и китайском |
| `:core-log` | Android library | `AppLog`: файл журнала, logcat и хранение с ротацией |
| `:data` | Android library | `SharedPreferences`-хранилища, загрузка подписок, use-case'ы, `StoreProfileSource` |
| `:engine` | Android library | `EngineBootstrap`: регистрация ядер и Android-моста `VpnService` |
| `:android-vpn` (`vpn/android-vpn`) | Android library | Системный `VpnService` (`TunVpnService`), Kill Switch, нейтральный к ядру |
| `:linux-vpn` (`vpn/linux-vpn`) | JVM library | Linux-туннель: `/dev/net/tun` через JNA, policy routing, DNS, Kill Switch на nftables |
| `:windows-vpn` (`vpn/windows-vpn`) | JVM library | Windows-туннель: Wintun через JNA, адрес/DNS/маршруты PowerShell, Kill Switch на Windows Firewall |
| `:xray` (`engines/xray`) | Android library | Реализация `VpnCore` для xray: `XrayEngine`, `GeoAssets` |
| `:xray-config` (`engines/xray-config`) | JVM library | Общие сборщики xray-конфига (`XrayConfigBuilder`, `XrayConfigAssembly`) для Android- и десктопного ядра |
| `:xray-desktop` (`engines/xray-desktop`) | JVM library | `DesktopXrayEngine`: ядро xray отдельным процессом для Linux/Windows, передача tun-fd через `posix_spawn` |
| `:desktop-app` (`desktop`) | JVM application | Десктопная оболочка на Compose Multiplatform + SUI: профили JSON, подключение, журнал, настройки; сборка в переносимый дистрибутив |
| `xray/` | Go-модуль | Обёртка над xray-core (Android AAR) и `cmd/desktop` — CLI для десктопных ядер |

**Как добавить новое ядро.** Создайте модуль, реализуйте `VpnCore` и зарегистрируйте его в `EngineBootstrap.ensure` рядом с `XrayEngine`. Менять `:ui` и платформенные VPN-модули не нужно: UI работает через `VpnConnector`, а мост передаёт ядру `TunDevice` — дескриптор tun (Android/Linux) или имя Wintun-адаптера (Windows).

**Десктопные мосты.** `:linux-vpn` и `:windows-vpn` реализуют `VpnServiceBridge` (`LinuxVpnServiceBridge`, `WindowsVpnServiceBridge`) и регистрируют десктопное ядро `:xray-desktop` через `LinuxEngineBootstrap.install(profileSource)` / `WindowsEngineBootstrap.install(profileSource)`. Дальше приложение десктопа зовёт `VpnConnector.start(DesktopPlatformContext)` / `stop(DesktopPlatformContext)`. Для Windows ядро получает `TunDevice.Named`, для Linux — `TunDevice.Descriptor`.

## 📋 Требования

| Инструмент | Версия |
|------------|--------|
| JDK | 25 (тесты — JDK 21 через Gradle toolchain) |
| Android SDK | `platforms;android-37.0`, `build-tools;36.0.0` |
| Android NDK | `29.0.14206865` |
| Go | 1.27.1 + `gomobile` |
| Gradle | 9.6.0 (wrapper) |

`gomobile` устанавливается скриптом сборки ядра автоматически, если его нет.

## 🏗 Сборка из исходников

### 1. Нативное ядро (`xray.aar`)

`xray.aar` собирается из Go-кода и публикуется в локальный Maven-репозиторий `local-maven/`. Готовая версия уже лежит в репозитории; пересобирайте её только после изменений в Go-коде:

```bash
./scripts/build-xray-aar.sh
```

Скрипт вызывает `gomobile bind -target=android` и собирает библиотеки сразу под все ABI, которые поддерживает gomobile.

### 1a. Десктопные ядра (`dist/xray`)

Для Linux и Windows ядро запускается отдельным процессом. Бинари собираются из `xray/cmd/desktop` (там явно подключён tun-инбаунд, которого нет в официальном `distro/all`):

```bash
./scripts/build-xray-desktop.sh            # linux-amd64, linux-arm64, windows-amd64, windows-arm64
./scripts/build-xray-desktop.sh linux/amd64
```

Результат — `dist/xray/<os>-<arch>/xray[.exe]`. `DesktopXrayEngine` ищет бинарь в таком порядке: `-Donebox.xray.bin=...` → `ONEBOX_XRAY_BIN` → `dist/xray/...` → `PATH`. `dist/` не коммитится.

### 1b. Десктопное приложение (Windows/Linux)

GUI-оболочка `:desktop-app` использует тот же `VpnConnector`, что и Android-приложение, и тот же дизайн-кит SUI (`:sui` собран как KMP для Android и JVM). Десктоп повторяет основной функционал Android: подписки по `https://`, ручной импорт ссылок `vless/vmess/trojan/ss`, JSON-конфигов и base64, список серверов с пингом, автообновление подписок, режимы TUN/Proxy, Kill Switch, фрагментация TLS, MUX и настройки сети. Сборка:

```bash
./scripts/fetch-wintun.sh          # Wintun 0.14.1 (Windows) → dist/wintun
./scripts/build-xray-desktop.sh    # бинари ядра → dist/xray
./gradlew :desktop-app:build       # дистрибутив и архивы

./scripts/build-windows-exe.sh     # OneBox.exe + JRE 21 → OneBox-windows-x64.zip
./scripts/build-appimage.sh        # Linux AppImage с JRE 21 внутри
./scripts/build-windows-setup.sh   # установщик Windows (setup.exe)
./scripts/build-linux-installers.sh # .run + пакеты Arch и Debian
```

Готовые файлы:

| Файл | Назначение |
|------|------------|
| `dist/OneBox-26.1.1-setup.exe` | Установщик Windows x64: ставит в `%LOCALAPPDATA%\Programs\OneBox`, ярлыки и удаление через «Приложения и возможности». JRE внутри |
| `dist/onebox-26.1.1-1-x86_64.pkg.tar.zst` | Пакет Arch Linux: `sudo pacman -U ...` |
| `dist/OneBox-26.1.1-amd64.deb` | Пакет Debian/Ubuntu: `sudo apt install ./...deb` |
| `dist/OneBox-26.1.1-linux-installer.run` | Универсальный установщик Linux без root: ставит в `~/.local`, ярлык в меню приложений |
| `dist/OneBox-26.1.1-x86_64.AppImage` | Linux x86_64: один самодостаточный файл с JRE 21 и xray |
| `dist/OneBox-windows-x64.zip` | Windows x64 без установки: `OneBox.exe` + JRE 21 + xray |
| `dist/OneBox.exe` | Лаунчер Windows отдельно (нужны соседние `lib/` и `runtime/` — используйте zip) |
| `dist/OneBox-desktop-universal.zip` | Windows и Linux без JRE: `OneBox/bin/OneBox.bat` / `OneBox/bin/OneBox`, Java 11+ |
| `dist/OneBox-desktop-linux.tar.gz` | То же для Linux (tar сохраняет права `+x`) |

В GitHub Release файлы публикуются с версией в имени:
`OneBox-<версия>-desktop-universal.zip`, `OneBox-<версия>-desktop-linux.tar.gz`,
`OneBox-<версия>-windows-x64.zip`, `OneBox-<версия>-windows-x64.exe`.

Внутри архивов уже лежат `dist/xray/...` и `wintun.dll`, поэтому приложение находит ядро автоматически. На Linux нужны права root (или `CAP_NET_ADMIN`) и утилиты `ip`, `nft`, `resolvectl`; на Windows — права администратора (лаунчер сам запрашивает UAC). JRE для самодостаточных сборок скачивается один раз в `build/runtimes/`.

Установка вместо распаковки:

```bash
# Arch Linux
sudo pacman -U onebox-26.1.1-1-x86_64.pkg.tar.zst

# Debian / Ubuntu
sudo apt install ./OneBox-26.1.1-amd64.deb

# Любой Linux без root (в ~/.local, удаление — onebox-uninstall)
chmod +x OneBox-26.1.1-linux-installer.run
./OneBox-26.1.1-linux-installer.run
```

Windows: запустить `OneBox-26.1.1-setup.exe` (права администратора не нужны для установки) и следовать подсказкам; удаление — «Параметры → Приложения → OneBox».

### 2. Приложение

Дизайн-кит SUI встроен в репозиторий модулем `:sui` — отдельный клон рядом с OneBox не требуется.

```bash
# Отладочная сборка
./gradlew assembleDebug

# Тесты и линт
./gradlew testDebugUnitTest lintDebug

# Подписанный релиз: отдельные APK по ABI + универсальный
# (нужен keystore.properties, см. раздел «Подпись релиза»)
./gradlew assembleRelease bundleRelease
```

`assembleRelease` благодаря `splits.abi` собирает сразу четыре APK. В каждом ABI-специфичном APK лежит только своё нативное ядро xray, в универсальном — все три:

- `app/build/outputs/apk/release/app-arm64-v8a-release.apk`
- `app/build/outputs/apk/release/app-armeabi-v7a-release.apk`
- `app/build/outputs/apk/release/app-x86_64-release.apk`
- `app/build/outputs/apk/release/app-universal-release.apk`
- `app/build/outputs/bundle/release/app-release.aab`
- `app/build/outputs/mapping/release/mapping.txt`

> **Почему `xray.aar` не лежит в `engines/xray`?** `engines/xray` — это библиотечный Android-модуль, а AGP не разрешает библиотеке подключать локальный `.aar`. Поэтому AAR публикуется в `local-maven/` и подключается как обычная зависимость `xray:xray:1.0.0@aar`.

## 📦 Размер APK

Релиз собирается в двух видах: отдельные APK по архитектурам и один универсальный. Настройка — `splits.abi` в [`app/build.gradle.kts`](app/build.gradle.kts).

| APK | Нативное ядро внутри | Размер |
|-----|----------------------|--------|
| `app-arm64-v8a-release.apk` | `lib/arm64-v8a/libgojni.so` | ~35 МБ |
| `app-armeabi-v7a-release.apk` | `lib/armeabi-v7a/libgojni.so` | ~34 МБ |
| `app-x86_64-release.apk` | `lib/x86_64/libgojni.so` | ~37 МБ |
| `app-universal-release.apk` | все три ядра | ~101 МБ |

Почти весь объём занимает Go-ядро xray, а не Kotlin-код. Нативные библиотеки лежат в APK **без сжатия** (`Stored`) — это стандартное поведение AGP 9 для быстрой установки, поэтому каждая ABI добавляет к размеру свой полный вес.

Что уменьшает размер:

1. **Отказ от `x86_64`.** Эта ABI нужна только эмулятору; её удаление из `splits.abi.include` убирает ~37 МБ из универсального APK.
2. **App Bundle.** При публикации через магазин AAB доставляется по ABI: пользователь скачивает только свою архитектуру (~35 МБ, а не ~101 МБ).
3. **Сжатие нативных библиотек.** `packaging { jniLibs { useLegacyPackaging = true } }` уменьшает файл, но замедляет установку и запуск.
4. **Урезание xray-core.** `main/distro/all` импортирует все прокси и транспорты. Если не нужны WireGuard, Tor, QUIC и экзотические протоколы, можно подключать только используемые пакеты.
5. **GeoIP/GeoSite не вшивать.** Датасеты весят около 19 МБ; приложение скачивает их лениво в `noBackupFilesDir`.

## 🔐 Подпись релиза

Параметры keystore читаются из `keystore.properties` в корне проекта:

```properties
storeFile=onebox-release.jks
storePassword=...
keyAlias=onebox
keyPassword=...
```

Сам `*.jks` / `*.keystore` и `keystore.properties` в репозиторий не добавляются. Без `keystore.properties` сборка `release` останется неподписанной.

## 🧪 Тесты

```bash
# Все unit-тесты
./gradlew testDebugUnitTest

# Только парсинг подписок и ссылок
./gradlew :core-parsing:testDebugUnitTest

# Только сборка конфига xray и round-trip снапшота
./gradlew :xray:testDebugUnitTest
```

Тесты `:core-parsing` и `:xray` используют Robolectric и запускаются на JDK 21, даже если сборка идёт на JDK 25.

## 📦 Релизы

Релизы собираются локально или через GitHub Actions.

### Нумерация версий

Версия состоит из трёх чисел — `год.мажор.патч` (например, `26.1.1`):

| Часть | Что означает | Пример |
|-------|--------------|--------|
| **год** | Год релизной линейки, две последние цифры. Меняется раз в год и задаёт общий отсчёт. | `26` — 2026 год |
| **мажор** | Крупное обновление внутри года: новые функции, заметные изменения поведения. Начинается с `0`. | `26.1.0` — первый мажор 2026 года |
| **патч** | Исправления ошибок и мелкие правки поверх текущего мажора. Начинается с `0`, растёт при каждом выпуске. | `26.1.1` — первый патч к `26.1.0` |

Когда выпускается новый мажор, счётчик патча сбрасывается в `0`: после `26.1.3` идёт `26.2.0`. Новый год также сбрасывает мажор и патч: после `26.9.2` может идти `27.0.0`.

`versionCode` вычисляется из тех же чисел и должен только возрастать:

```
versionCode = год * 10000 + мажор * 100 + патч
```

| Версия | versionCode | Как получилось |
|--------|-------------|----------------|
| `26.0.1` | `260001` | `26*10000 + 0*100 + 1` |
| `26.0.6` | `260006` | `26*10000 + 0*100 + 6` |
| `26.1.0` | `260100` | `26*10000 + 1*100 + 0` |
| `26.1.1` | `260101` | `26*10000 + 1*100 + 1` |

Суффиксы вроде `-alpha` и `-beta` добавляются только к `versionName` для предварительных сборок; на `versionCode` они не влияют, поэтому перед стабильным релизом его всё равно нужно увеличить.

### Локальный релиз

1. Обновите `versionName` и `versionCode` в [`app/build.gradle.kts`](app/build.gradle.kts).
2. Соберите APK и переносимые десктопные архивы:
   ```bash
   ./gradlew assembleRelease \
     :desktop-app:packageDesktopZip :desktop-app:packageDesktopTar
   ```
   Для полного набора десктопных артефактов также выполните
   `scripts/build-linux-installers.sh` и `scripts/build-windows-setup.sh`
   (предварительно нужны `scripts/build-xray-desktop.sh` и `scripts/fetch-wintun.sh`).
3. Скопируйте APK в `dist/` под именами `OneBox-<версия>-<abi>.apk` и `OneBox-<версия>-universal.apk`, AAB — как `OneBox-<версия>.aab`.
4. Сохраните `mapping.txt` как `dist/mapping-<версия>.txt` — он нужен для разбора обфусцированных крашей.
5. Снимите контрольные суммы и приложите файлы к GitHub Release:

```bash
cd dist
sha256sum OneBox-<версия>-* onebox-<версия>-* mapping-<версия>.txt > SHA256SUMS.txt
```

6. Поставьте тег и отправьте его в удалённый репозиторий:

```bash
git tag -a v<версия> -m "OneBox <версия>"
git push origin main --tags
```

## 🚀 CI/CD (GitHub Actions)

В `.github/workflows/` два workflow:

| Workflow | Триггер | Назначение |
|----------|---------|------------|
| `ci.yml` | push в `main`, ручной запуск | Быстрые тесты `:core-parsing`, сборка подписанного `assembleRelease`, проверка состава нативных ядер, артефакты и привязка к последнему тегу |
| `release.yml` | push тега `v*` или числового тега | Проверка, что тег указывает на `main`; сборка APK, десктопных ядер xray, AppImage, `.run`, пакетов Arch/Debian, Windows setup/portable и переносимых архивов; контрольные суммы и GitHub Release |

### APK в CI

Оба workflow собирают `assembleRelease`, а `splits.abi` в `app/build.gradle.kts` даёт четыре APK:

| APK | Ядро xray |
|-----|-----------|
| `app-arm64-v8a-release.apk` | `lib/arm64-v8a/libgojni.so` |
| `app-armeabi-v7a-release.apk` | `lib/armeabi-v7a/libgojni.so` |
| `app-x86_64-release.apk` | `lib/x86_64/libgojni.so` |
| `app-universal-release.apk` | все три ядра |

Перед публикацией workflow проверяет через `unzip -l`, что в ABI-специфичном APK ровно одно ядро `libgojni.so`, а в универсальном — три. В релиз они попадают как `OneBox-<версия>-<abi>.apk` и `OneBox-<версия>-universal.apk`.

AAB workflow не собирает — его нужно собрать локально (`./gradlew bundleRelease`) и приложить к релизу отдельно, если он нужен для магазина.

### Секреты релиза

Для подписанного релиза настройте в **Settings → Secrets and variables → Actions** репозитория:

| Секрет | Источник | Описание |
|--------|----------|----------|
| `KEYSTORE_BASE64` | `base64 -w0 onebox-release.jks` | Base64-кодированный файл keystore |
| `KEYSTORE_PASSWORD` | `keystore.properties` | `storePassword` |
| `KEY_ALIAS` | `keystore.properties` | `keyAlias` |
| `KEY_PASSWORD` | `keystore.properties` | `keyPassword` |

Сам `onebox-release.jks` и `keystore.properties` **не хранятся в Git** (см. `.gitignore`).
Если секреты не заданы, workflow соберёт APK/AAB **без подписи** — подходит только для тестирования.

### Как выпустить релиз

1. Обновите `versionName` и `versionCode` в `app/build.gradle.kts` (версия должна расти).
2. Запушите тег:

```bash
git tag -a v<версия> -m "OneBox <версия>"
git push origin v<версия>
```

3. `release.yml` соберёт артефакты, создаст `SHA256SUMS.txt` и опубликует GitHub Release с файлами:
   - `OneBox-<версия>-universal.apk` (универсальный, все ABI) и APK по ABI;
   - `OneBox-<версия>-setup.exe`, `OneBox-<версия>-windows-x64.zip`, `OneBox-<версия>-windows-x64.exe`;
   - `OneBox-<версия>-x86_64.AppImage`, `OneBox-<версия>-linux-installer.run`;
   - `onebox-<версия>-1-x86_64.pkg.tar.zst`, `OneBox-<версия>-amd64.deb`;
   - `OneBox-<версия>-desktop-universal.zip`, `OneBox-<версия>-desktop-linux.tar.gz`;
   - `mapping-<версия>.txt`, `SHA256SUMS.txt`.

## ❓ Частые проблемы

| Проблема | Решение |
|----------|---------|
| `Could not find xray:xray:1.0.0` | Запустите `./scripts/build-xray-aar.sh` |
| `NDK not found` | Установите NDK `29.0.14206865` через SDK Manager или задайте `ANDROID_NDK_HOME` |
| Тесты падают на Java 25 | Проверьте, что Gradle toolchain 21 установлен; модули настраивают его автоматически |
| Release без подписи | Создайте `keystore.properties` (см. раздел «Подпись релиза») |
| Подписка не импортируется | Поддерживается только `https://`; проверьте формат ссылки и доступность сервера |
| APK весит ~100 МБ | Это универсальная сборка с тремя ABI; возьмите APK под свою архитектуру (~35 МБ) |
| Не работают `geoip:`/`geosite:` правила | Датасеты скачиваются при подключении; после неудачной загрузки повтор происходит не чаще раза в 5 минут |

## 📄 Лицензия

OneBox распространяется по лицензии [GPL-3.0](LICENSE/GPL-3.0.txt).
Полный список сторонних компонентов и их лицензий — в [LICENSE/THIRD-PARTY-NOTICES.md](LICENSE/THIRD-PARTY-NOTICES.md).
Используемый xray-core распространяется по [MPL-2.0](LICENSE/licenses/MPL-2.0.txt).
