# VPN-слой OneBox

Общий контракт живёт в `:api` (KMP: `commonMain` + `androidMain` + `jvmMain`).
Платформенные реализации разделены на три модуля:

| Модуль | Платформа | Что поднимает |
|--------|-----------|---------------|
| `android-vpn/` | Android | системный `VpnService` (`TunVpnService`), foreground-уведомление, Kill Switch |
| `linux-vpn/` | Linux JVM | `/dev/net/tun` через JNA, policy routing (`ip rule`/`ip route`), DNS (`resolvectl`), Kill Switch (`nftables`) |
| `windows-vpn/` | Windows JVM | адаптер Wintun через JNA, адрес/DNS/маршруты через PowerShell, Kill Switch (Windows Firewall) |

## Контракт

- `VpnServiceBridge` — `start`/`stop`/`startKillSwitch`/`stopKillSwitch`.
- `VpnCore` — ядро; получает `TunDevice`:
  - `TunDevice.Descriptor(fd, mtu)` — Android и Linux;
  - `TunDevice.Named(name, mtu)` — Windows (Wintun не отдаёт POSIX-fd).
- `VpnConnector` — единый фасад для UI; регистрация моста и ядра, статусы,
  пинги, трафик. На десктопе `PlatformContext` — это `DesktopPlatformContext`.

## Linux

Нужны права root (или `CAP_NET_ADMIN`): открытие `/dev/net/tun` и правка
маршрутов/nftables. Утилиты `ip` и `nft` должны быть в `PATH`; DNS
настраивается только при наличии `resolvectl` (systemd-resolved).

```kotlin
LinuxEngineBootstrap.install(profileSource)  // регистрирует ядро, мост и init
VpnConnector.start(DesktopPlatformContext)
```

## Windows

Нужны права администратора и `wintun.dll` (рядом с приложением или в `PATH`).
Маршруты и DNS настраиваются через PowerShell (`New-NetIPAddress`,
`New-NetRoute`, `Set-DnsClientServerAddress`), Kill Switch меняет
`DefaultOutboundAction` профилей Windows Firewall и восстанавливает его
при выключении.

```kotlin
WindowsEngineBootstrap.install(profileSource)  // регистрирует ядро, мост и init
VpnConnector.start(DesktopPlatformContext)
```

> Десктопное ядро — `:xray-desktop` (`DesktopXrayEngine`): отдельный процесс
> xray, конфиг собирает общий `:xray-config`. Linux передаёт tun как
> унаследованный `fd` 3 (через `posix_spawn`, потому что `ProcessBuilder`
> закрывает дескрипторы), Windows — по имени Wintun-адаптера. Бинари
> собираются `scripts/build-xray-desktop.sh` в `dist/xray/<os>-<arch>/`.
