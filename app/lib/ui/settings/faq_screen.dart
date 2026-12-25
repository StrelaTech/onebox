import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../../app_state.dart';
import '../common.dart';
import '../motion.dart';

class _FaqEntry {
  const _FaqEntry(this.question, this.answer);
  final String question;
  final String answer;
}

const Map<String, List<_FaqEntry>> _faq = {
  'ru': [
    _FaqEntry(
      'Нужны ли root-права для работы OneBox на Linux?',
      'Нет для Proxy-режима и интерфейса. Для TUN и Kill Switch нужны CAP_NET_ADMIN у процесса OneBox и root-доступ к ip, nft и resolvectl. В пакетах Arch, Debian/Ubuntu, Fedora/RHEL/openSUSE и в .run, запущенном через sudo, права настраиваются автоматически. Для .run от обычного пользователя и AppImage нужна ручная настройка.',
    ),
    _FaqEntry(
      'Права для TUN настроятся автоматически, если я скачаю пакет?',
      'Да, если это .deb, Arch-пакет, .rpm или .run, запущенный через sudo. При установке выполняются setcap cap_net_admin+ep /opt/onebox/onebox, создаются sudo-обёртки /opt/onebox/privbin/* и правило /etc/sudoers.d/onebox. Для .run от обычного пользователя и AppImage — нет, там права нужно настроить вручную (см. FAQ.md в репозитории).',
    ),
    _FaqEntry(
      'Почему нельзя просто запустить всё от root?',
      'Можно, но не нужно: GUI и xray получили бы лишние привилегии. OneBox выдаёт capability только Flutter-бинарю, а сетевые команды выполняет через узкие sudo-обёртки. Сам xray запускается дочерним процессом от того же пользователя и получает готовый TUN-fd как fd 3.',
    ),
    _FaqEntry(
      'Почему xray — отдельный бинарь, а не встроен в приложение?',
      'Так проще обновлять ядро xray независимо от Flutter и Go-ядра, а также использовать разные сборки под платформы. OneBox передаёт xray временный JSON-конфиг и, в TUN-режиме, файловый дескриптор туннеля.',
    ),
    _FaqEntry(
      'Где хранятся настройки, подписки и логи?',
      'В каталоге данных приложения: на Linux — ~/.local/share/com.strela.onebox/data (settings.json, profiles.json, user_config.json, logs.log, кэш xray/geo*.dat), на Android — приватный каталог приложения, на Windows — %APPDATA% приложения. Данные не отправляются на серверы OneBox.',
    ),
    _FaqEntry(
      'Почему при первом подключении скачиваются geoip.dat и geosite.dat?',
      'Они не входят в APK и пакеты, чтобы уменьшить размер. Ядро лениво скачивает их с зеркал и кэширует рядом с данными; при отсутствии сети используются правила без geo-списков.',
    ),
    _FaqEntry(
      'Как отключить анимации?',
      '«Настройки» → «Внешний вид» → «Анимации». Переключатель сохраняется в settings.json и отключает анимации пузырей, кнопки подключения, вкладок, карточек и индикаторов.',
    ),
    _FaqEntry(
      'Почему в нижнем меню три пузыря?',
      'Это навигация по трём вкладкам: у невыбранной вкладки контурная иконка, у выбранной — закрашенная и раскрытая пилюля с подписью. Фоновых пузырей и орбит вокруг кнопки подключения нет.',
    ),
    _FaqEntry(
      'Как работает ping через Proxy?',
      'Для проверки задержки ядро временно поднимает отдельный xray с локальным SOCKS-inbound на свободном порту и делает HTTP/TCP-запрос через него; после проверки процесс и временный конфиг удаляются.',
    ),
    _FaqEntry(
      'Что делает Kill Switch на Linux?',
      'Создаёт nftables-таблицу inet onebox с политикой drop для output, разрешая только loopback, трафик через onebox0, established/related соединения и адрес VPN-сервера. При отключении таблица удаляется.',
    ),
    _FaqEntry(
      'Почему возникает ошибка liburl_launcher_linux_plugin.so?',
      'Flutter ставит RUNPATH=\$ORIGIN/lib. Когда на бинарь добавляется file capability, ядро включает secure-execution mode, и ld.so перестаёт искать библиотеки по \$ORIGIN. Пакеты прописывают абсолютный RUNPATH=/opt/onebox/lib через patchelf; при ручной установке это нужно сделать самостоятельно.',
    ),
    _FaqEntry(
      'Что делать, если TUN не подключается?',
      'ioctl TUNSETIFF: operation not permitted — нет cap_net_admin+ep или не загружен модуль tun (проверьте getcap и /dev/net/tun). sudo: a password is required — нет /etc/sudoers.d/onebox или пути утилит не совпадают с правилом. nft/resolvectl not found — установите nftables и systemd либо используйте Proxy-режим.',
    ),
    _FaqEntry(
      'Как удалить OneBox?',
      'Пакетным менеджером (sudo pacman -R onebox, sudo apt remove onebox, sudo dnf remove onebox) либо для .run — onebox-uninstall (или ./OneBox-...run --uninstall). Пакеты и .run удаляют /etc/sudoers.d/onebox; данные пользователя при удалении пакета не затрагиваются.',
    ),
    _FaqEntry(
      'Приложение собирает статистику или требует аккаунт?',
      'Нет. Аккаунта, рекламы, аналитики и телеметрии нет; сетевые запросы идут только к выбранным подпискам/серверам и зеркалам geo-файлов.',
    ),
    _FaqEntry(
      "Как добавить подписку или сервер?",
      "Подписка: вкладка «Серверы» → «Добавить» → вставьте https://-ссылку, отсканируйте QR-код, выберите файл или вставьте JSON/base64. Отдельный сервер: вставьте ссылку vless://, vmess://, trojan://, ss://, socks:// или hysteria2:// в то же поле. JSON-конфиг можно вставить целиком или отредактировать сервер через иконку JSON. После импорта выберите сервер и нажмите «Подключиться».",
    ),
    _FaqEntry(
      "Какой режим выбрать: TUN, Proxy или TUN + Proxy?",
      "TUN направляет весь трафик устройства через интерфейс onebox0 (на Linux нужны права CAP_NET_ADMIN и sudo-доступ к ip/nft/resolvectl). Proxy поднимает локальный SOCKS5 на 127.0.0.1:10808 и не требует root — удобен для AppImage и отдельных приложений. TUN + Proxy включает и туннель, и локальный прокси одновременно. Режим применяется при следующем подключении.",
    ),
    _FaqEntry(
      "VPN подключён, но интернет не работает. Что делать?",
      "Проверьте срок действия подписки и лимит трафика на сервере, попробуйте другой сервер или режим (например, Proxy вместо TUN), проверьте Kill Switch (он блокирует интернет при обрыве), посмотрите логи в «Настройки → Диагностика → Логи», на Linux проверьте права TUN и наличие nft/resolvectl, а также убедитесь, что системные дата и время верны.",
    ),
    _FaqEntry(
      "Почему не открываются отдельные сайты или приложения?",
      "Убедитесь, что сервер работает и не ограничен провайдером/регионом. Проверьте настройку «Блокировать рекламу» — иногда она затрагивает нужные домены. Проверьте «Исключённые маршруты»: попавшие туда подсети идут мимо VPN. Попробуйте сменить тип IP (IPv4/IPv6) или сервер.",
    ),
    _FaqEntry(
      "Почему низкая скорость или высокий пинг?",
      "Скорость зависит от сервера, расстояния и загрузки канала. Нажмите «Ping» и выберите сервер с минимальной задержкой, попробуйте другой протокол или сервер рядом, проверьте MTU туннеля (обычно 1420–1500), включите или отключите MUX, измените число параллельных соединений, проверьте фрагментацию TLS.",
    ),
    _FaqEntry(
      "Почему ping показывает «—»?",
      "Ping проверяет задержку через временный локальный xray. «—» означает, что сервер не ответил выбранным методом (GET/HEAD/TCP/ICMP) или запрос превысил тайм-аут. Попробуйте другой метод ping, увеличьте тайм-аут или выберите другой сервер; ICMP часто блокируется на сервере.",
    ),
    _FaqEntry(
      "Как работает блокировка рекламы?",
      "При подключении в маршрутизацию добавляются правила для рекламных и трекинговых доменов, которые блокируются на уровне ядра xray. Настройка применяется при следующем подключении; для отдельных сайтов её может потребоваться отключить.",
    ),
    _FaqEntry(
      "Что означают MTU, MUX, фрагментация TLS и исключённые маршруты?",
      "MTU — максимальный размер пакета туннеля; MUX — мультиплексирование соединений в один канал (VLESS/VMess/Trojan); фрагментация TLS — дробление TLS-хендшейка для обхода DPI; исключённые маршруты — CIDR-подсети, которые идут напрямую, мимо VPN (локальная сеть, принтеры, банковские сервисы).",
    ),
    _FaqEntry(
      "Почему Android закрывает VPN в фоне?",
      "Система ограничивает фоновую работу для экономии батареи. Разрешите OneBox работу в фоне, отключите оптимизацию батареи для приложения, включите «Автоподключение» и «Автозапуск при загрузке». Постоянное уведомление VPN помогает системе не выгружать соединение.",
    ),
    _FaqEntry(
      "Почему не обновляется подписка или пишет «Не удалось распознать формат»?",
      "Ссылка должна начинаться с https://, сервер подписки — быть доступен, срок действия — не истёк. Некоторым панелям нужен свой User-Agent (настраивается в разделе «Подписки»). Для ручного импорта подходят ссылки vless://, vmess://, trojan://, ss://, socks://, hysteria2://, JSON или base64; проверьте, что строка не обрезана, а JSON валиден.",
    ),
    _FaqEntry(
      "Как поделиться конфигами или импортировать их с другого устройства?",
      "В меню серверов и подписок доступны «Поделиться» (QR-код и текст) и «Импортировать» (QR-код камерой или изображение из галереи, файл или буфер обмена). На Linux и Windows вместо камеры выбирается изображение с QR-кодом. Можно экспортировать выбранные конфиги в файл и импортировать его на другом устройстве.",
    ),
    _FaqEntry(
      "Безопасен ли OneBox и хранит ли он логи моего трафика?",
      "OneBox — открытый клиент с исходным кодом на GitHub. Он не пропускает трафик через свои серверы и не отправляет данные третьим лицам. Журнал приложения хранится локально и нужен для диагностики; трафик идёт через выбранный вами VPN-сервер, за который отвечает его владелец.",
    ),
    _FaqEntry(
      "Почему Windows SmartScreen предупреждает о файле?",
      "Сборки Windows не подписаны платным сертификатом, поэтому SmartScreen показывает «Неизвестный издатель». Нажмите «Подробнее» → «Выполнить в любом случае». Скачивайте файлы только со страницы Releases официального репозитория.",
    ),
    _FaqEntry(
      "Как обновить OneBox?",
      "Скачайте свежий файл со страницы Releases: APK для Android, .deb/.rpm/пакет Arch/.run/AppImage для Linux, setup.exe или zip для Windows. Настройки и подписки сохраняются. На Linux обновите пакет через пакетный менеджер или переустановите .run.",
    ),
    _FaqEntry(
      "Можно ли использовать один конфиг на нескольких устройствах?",
      "OneBox не требует аккаунта и не ограничивает число устройств. Ограничения задаёт ваш VPN-сервер или подписка (лимит одновременных подключений/IP). Если сервер разрешает несколько устройств, конфиг можно импортировать на телефон и компьютер.",
    ),
    _FaqEntry(
      "Почему после отключения пропал интернет или остались правила?",
      "При штатном отключении OneBox удаляет маршруты, ip rule, DNS и nftables-таблицу. Если процесс завершился аварийно, правила могут остаться: на Linux удалите их вручную (sudo ip rule del priority 100 lookup 100, sudo nft delete table inet onebox). Если интернет пропал из-за Kill Switch, отключите его и переподключитесь.",
    ),
    _FaqEntry(
      "Как сменить язык, тему или размер текста?",
      "«Настройки» → «Внешний вид»: тема (системная, светлая, тёмная, зелёная, AMOLED), размер текста, язык интерфейса и переключатель анимаций.",
    ),
    _FaqEntry(
      "Как собрать логи и сообщить об ошибке?",
      "«Настройки» → «Диагностика» → «Поделиться логами» — приложение сформирует текстовый файл с журналом. На Linux и Windows откроется диалог сохранения файла, на Android — меню «Поделиться». Приложите файл к issue на GitHub и опишите шаги, версию приложения и ОС.",
    ),
  ],
  'en': [
    _FaqEntry(
      'Does OneBox on Linux need root privileges?',
      'No for Proxy mode and the UI. TUN and Kill Switch require CAP_NET_ADMIN for OneBox and root access to ip, nft and resolvectl. Arch, Debian/Ubuntu and Fedora/RHEL/openSUSE packages, as well as .run launched with sudo, configure this automatically. A non-root .run install and AppImage require manual setup.',
    ),
    _FaqEntry(
      'Are TUN permissions configured automatically when I install a package?',
      'Yes for .deb, Arch packages, .rpm, and .run launched via sudo. Installation runs setcap cap_net_admin+ep /opt/onebox/onebox, creates sudo wrappers in /opt/onebox/privbin/* and the /etc/sudoers.d/onebox rule. Not for a non-root .run install or AppImage — those need manual setup (see FAQ.md in the repository).',
    ),
    _FaqEntry(
      'Why not just run everything as root?',
      'You can, but there is no need: the GUI and xray would get unnecessary privileges. OneBox grants the capability only to the Flutter binary and runs network commands through narrow sudo wrappers. xray runs as a child process of the same user and receives the TUN fd as fd 3.',
    ),
    _FaqEntry(
      'Why is xray a separate binary instead of being embedded?',
      'This makes it easier to update xray independently of the Flutter and Go core, and to ship platform-specific builds. OneBox passes a temporary JSON config and, in TUN mode, the tunnel file descriptor to xray.',
    ),
    _FaqEntry(
      'Where are settings, subscriptions and logs stored?',
      'In the app data directory: on Linux — ~/.local/share/com.strela.onebox/data (settings.json, profiles.json, user_config.json, logs.log, xray/geo*.dat cache), on Android — the app private directory, on Windows — the app %APPDATA% directory. Data is not sent to OneBox servers.',
    ),
    _FaqEntry(
      'Why are geoip.dat and geosite.dat downloaded on first connection?',
      'They are not bundled into the APK or packages to keep them small. The core lazily downloads them from mirrors and caches them next to the data; without network access it uses rules without geo lists.',
    ),
    _FaqEntry(
      'How do I disable animations?',
      'Settings → Appearance → Animations. The switch is saved to settings.json and disables bubble, connect button, tab, card and indicator animations.',
    ),
    _FaqEntry(
      'Why does the bottom navigation have three bubbles?',
      'It navigates between three tabs: unselected tabs use an outline icon, the selected one gets a filled icon and an expanded pill with its label. There are no background bubbles or orbits around the connect button.',
    ),
    _FaqEntry(
      'How does ping through Proxy work?',
      'To measure latency the core temporarily starts a separate xray with a local SOCKS inbound on a free port and performs an HTTP/TCP request through it; after the check the process and temporary config are removed.',
    ),
    _FaqEntry(
      'What does Kill Switch do on Linux?',
      'It creates the nftables table inet onebox with a drop policy for output, allowing only loopback, traffic through onebox0, established/related connections and the VPN server address. The table is removed on disconnect.',
    ),
    _FaqEntry(
      'Why does the liburl_launcher_linux_plugin.so error occur?',
      'Flutter sets RUNPATH=\$ORIGIN/lib. When a file capability is added to the binary, the kernel enables secure-execution mode and ld.so stops resolving libraries relative to \$ORIGIN. Packages set an absolute RUNPATH=/opt/onebox/lib with patchelf; manual installs must do the same.',
    ),
    _FaqEntry(
      'What if TUN fails to connect?',
      'ioctl TUNSETIFF: operation not permitted — cap_net_admin+ep is missing or the tun module is not loaded (check getcap and /dev/net/tun). sudo: a password is required — /etc/sudoers.d/onebox is missing or utility paths differ from the rule. nft/resolvectl not found — install nftables and systemd, or use Proxy mode.',
    ),
    _FaqEntry(
      'How do I uninstall OneBox?',
      'Use your package manager (sudo pacman -R onebox, sudo apt remove onebox, sudo dnf remove onebox) or for .run — onebox-uninstall (or ./OneBox-...run --uninstall). Packages and .run remove /etc/sudoers.d/onebox; user data is not removed when uninstalling a package.',
    ),
    _FaqEntry(
      'Does the app collect statistics or require an account?',
      'No. There is no account, ads, analytics or telemetry; network requests go only to selected subscriptions/servers and geo-file mirrors.',
    ),
    _FaqEntry(
      "How do I add a subscription or a server?",
      "Subscription: Servers tab → Add → paste an https:// link, scan a QR code, pick a file or paste JSON/base64. Single server: paste a vless://, vmess://, trojan://, ss://, socks:// or hysteria2:// link into the same field. You can also paste a full JSON config or edit a server via the JSON icon. After importing, select the server and tap Connect.",
    ),
    _FaqEntry(
      "Which mode should I choose: TUN, Proxy or TUN + Proxy?",
      "TUN routes all device traffic through the onebox0 interface (on Linux it needs CAP_NET_ADMIN and sudo access to ip/nft/resolvectl). Proxy starts a local SOCKS5 server on 127.0.0.1:10808 and needs no root — handy for AppImage and individual apps. TUN + Proxy enables both the tunnel and the local proxy. The mode applies on the next connection.",
    ),
    _FaqEntry(
      "VPN is connected but there is no internet. What should I do?",
      "Check the subscription expiry and traffic limit, try another server or mode (for example Proxy instead of TUN), check Kill Switch (it blocks internet when the tunnel drops), inspect Settings → Diagnostics → Logs, on Linux verify TUN permissions and nft/resolvectl availability, and make sure the system date and time are correct.",
    ),
    _FaqEntry(
      "Why do some websites or apps not open?",
      "Make sure the server works and is not restricted by your ISP or region. Check Block ads — it may affect the domains you need. Check Excluded routes: matching subnets bypass the VPN. Try changing the IP type (IPv4/IPv6) or another server.",
    ),
    _FaqEntry(
      "Why is the speed low or ping high?",
      "Speed depends on the server, distance and network load. Tap Ping and pick a server with the lowest latency, try another protocol or a nearby server, check the tunnel MTU (usually 1420–1500), toggle MUX, change the number of parallel connections and check TLS fragmentation.",
    ),
    _FaqEntry(
      "Why does ping show a dash?",
      "Ping measures latency through a temporary local xray. A dash means the server did not answer the selected method (GET/HEAD/TCP/ICMP) or the request timed out. Try another ping method, increase the timeout or pick another server; ICMP is often blocked on servers.",
    ),
    _FaqEntry(
      "How does ad blocking work?",
      "When connecting, rules for ad and tracking domains are added to the routing and blocked inside the xray core. The setting applies on the next connection; you may need to disable it for some websites.",
    ),
    _FaqEntry(
      "What do MTU, MUX, TLS fragmentation and excluded routes mean?",
      "MTU is the maximum tunnel packet size; MUX multiplexes connections into one channel (VLESS/VMess/Trojan); TLS fragmentation splits the TLS handshake to bypass DPI; excluded routes are CIDR subnets that go directly, bypassing the VPN (local network, printers, banking services).",
    ),
    _FaqEntry(
      "Why does Android kill the VPN in the background?",
      "Android limits background work to save battery. Allow OneBox to run in the background, disable battery optimization for the app, and enable Auto-connect and Auto-start on boot. The persistent VPN notification helps keep the connection alive.",
    ),
    _FaqEntry(
      "Why does the subscription fail to update or say the format is not recognized?",
      "The link must start with https://, the subscription server must be reachable and the subscription must not be expired. Some panels require a specific User-Agent (configured in Subscriptions). Manual import accepts vless://, vmess://, trojan://, ss://, socks://, hysteria2:// links, JSON or base64; make sure the string is not truncated and the JSON is valid.",
    ),
    _FaqEntry(
      "How do I share configs or import them from another device?",
      "In the servers and subscriptions menus use Share (QR code and text) and Import (camera QR or image from gallery, file or clipboard). On Linux and Windows you pick a QR image instead of using the camera. You can also export selected configs to a file and import it on another device.",
    ),
    _FaqEntry(
      "Is OneBox safe and does it log my traffic?",
      "OneBox is an open-source client on GitHub. It does not route traffic through its own servers or send data to third parties. The app log is stored locally for diagnostics; traffic goes through the VPN server you selected, which is controlled by its owner.",
    ),
    _FaqEntry(
      "Why does Windows SmartScreen warn about the file?",
      "Windows builds are not signed with a paid certificate, so SmartScreen shows Unknown publisher. Click More info → Run anyway. Only download files from the Releases page of the official repository.",
    ),
    _FaqEntry(
      "How do I update OneBox?",
      "Download the latest file from Releases: APK for Android, .deb/.rpm/Arch package/.run/AppImage for Linux, setup.exe or zip for Windows. Settings and subscriptions are preserved. On Linux update the package with your package manager or reinstall .run.",
    ),
    _FaqEntry(
      "Can I use one config on multiple devices?",
      "OneBox has no account and does not limit the number of devices. Limits are set by your VPN server or subscription (simultaneous connections/IP limit). If the server allows multiple devices, you can import the config on your phone and computer.",
    ),
    _FaqEntry(
      "Why did internet stop working or rules remain after disconnect?",
      "On normal disconnect OneBox removes routes, ip rules, DNS settings and the nftables table. If the process crashed, rules may remain: on Linux remove them manually (sudo ip rule del priority 100 lookup 100, sudo nft delete table inet onebox). If Kill Switch caused the outage, turn it off and reconnect.",
    ),
    _FaqEntry(
      "How do I change the language, theme or text size?",
      "Settings → Appearance: theme (system, light, dark, green, AMOLED), text size, interface language and the animations switch.",
    ),
    _FaqEntry(
      "How do I collect logs and report a bug?",
      "Settings → Diagnostics → Share logs — the app creates a text file with the journal. On Linux and Windows a save dialog opens, on Android the system share sheet opens. Attach the file to a GitHub issue and describe the reproduction steps, app version and OS.",
    ),
  ],
  'fa': [
    _FaqEntry(
      'آیا OneBox در لینوکس به دسترسی root نیاز دارد؟',
      'برای حالت Proxy و رابط کاربری خیر. برای TUN و Kill Switch به CAP_NET_ADMIN برای OneBox و دسترسی root به ip، nft و resolvectl نیاز است. بسته‌های Arch، Debian/Ubuntu و Fedora/RHEL/openSUSE و همچنین .run که با sudo اجرا شود این را به‌طور خودکار تنظیم می‌کنند. نصب .run بدون root و AppImage نیاز به تنظیم دستی دارند.',
    ),
    _FaqEntry(
      'آیا هنگام نصب بسته، مجوزهای TUN به‌طور خودکار تنظیم می‌شوند؟',
      'بله برای .deb، بسته Arch، .rpm و .run که با sudo اجرا شود. هنگام نصب دستور setcap cap_net_admin+ep /opt/onebox/onebox اجرا می‌شود و پوشش‌های sudo در /opt/onebox/privbin/* و قانون /etc/sudoers.d/onebox ساخته می‌شوند. برای .run بدون root و AppImage خیر — نیاز به تنظیم دستی دارند (FAQ.md در مخزن را ببینید).',
    ),
    _FaqEntry(
      'چرا همه چیز را با root اجرا نکنیم؟',
      'می‌توان، اما لازم نیست: رابط گرافیکی و xray مجوزهای اضافی می‌گرفتند. OneBox فقط به باینری Flutter قابلیت می‌دهد و دستورات شبکه را از طریق پوشش‌های محدود sudo اجرا می‌کند. xray به‌عنوان فرآیند فرزند همان کاربر اجرا می‌شود و TUN fd را به‌صورت fd 3 دریافت می‌کند.',
    ),
    _FaqEntry(
      'چرا xray یک باینری جداگانه است و در برنامه ادغام نشده؟',
      'این کار به‌روزرسانی هسته xray را مستقل از Flutter و هسته Go آسان‌تر می‌کند و امکان ساخت نسخه‌های مخصوص هر پلتفرم را می‌دهد. OneBox یک پیکربندی JSON موقت و در حالت TUN یک توصیف‌گر فایل تونل به xray می‌دهد.',
    ),
    _FaqEntry(
      'تنظیمات، اشتراک‌ها و گزارش‌ها کجا ذخیره می‌شوند؟',
      'در پوشه داده برنامه: در لینوکس — ~/.local/share/com.strela.onebox/data (settings.json، profiles.json، user_config.json، logs.log، کش xray/geo*.dat)، در اندروید — پوشه خصوصی برنامه، در ویندوز — پوشه %APPDATA% برنامه. داده‌ها به سرورهای OneBox ارسال نمی‌شوند.',
    ),
    _FaqEntry(
      'چرا در اولین اتصال geoip.dat و geosite.dat دانلود می‌شوند؟',
      'برای کوچک ماندن حجم APK و بسته‌ها همراه آن‌ها نیستند. هسته آن‌ها را به‌صورت تنبل از آینه‌ها دانلود و کنار داده‌ها کش می‌کند؛ بدون شبکه از قوانین بدون فهرست‌های geo استفاده می‌شود.',
    ),
    _FaqEntry(
      'چگونه انیمیشن‌ها را غیرفعال کنیم؟',
      '«تنظیمات» ← «ظاهر» ← «انیمیشن‌ها». این کلید در settings.json ذخیره می‌شود و انیمیشن‌های حباب‌ها، دکمه اتصال، زبانه‌ها، کارت‌ها و نشانگرها را غیرفعال می‌کند.',
    ),
    _FaqEntry(
      'چرا منوی پایین سه حباب دارد؟',
      'این منو بین سه زبانه جابه‌جا می‌شود: زبانه انتخاب‌نشده آیکون خطی دارد و زبانه انتخاب‌شده آیکون پر و کپسول بازشده با برچسب دارد. حباب پس‌زمینه یا مدار دور دکمه اتصال وجود ندارد.',
    ),
    _FaqEntry(
      'Ping از طریق Proxy چگونه کار می‌کند؟',
      'برای اندازه‌گیری تأخیر، هسته موقتاً یک xray جداگانه با ورودی SOCKS محلی روی پورت آزاد اجرا می‌کند و یک درخواست HTTP/TCP از آن انجام می‌دهد؛ پس از بررسی فرآیند و پیکربندی موقت حذف می‌شوند.',
    ),
    _FaqEntry(
      'Kill Switch در لینوکس چه می‌کند؟',
      'جدول nftables با نام inet onebox و سیاست drop برای output می‌سازد و فقط loopback، ترافیک onebox0، اتصالات established/related و آدرس سرور VPN را مجاز می‌کند. هنگام قطع اتصال جدول حذف می‌شود.',
    ),
    _FaqEntry(
      'چرا خطای liburl_launcher_linux_plugin.so رخ می‌دهد؟',
      'Flutter مقدار RUNPATH=\$ORIGIN/lib را تنظیم می‌کند. با افزودن file capability به باینری، هسته حالت secure-execution را فعال می‌کند و ld.so کتابخانه‌ها را نسبت به \$ORIGIN پیدا نمی‌کند. بسته‌ها با patchelf مقدار مطلق RUNPATH=/opt/onebox/lib را تنظیم می‌کنند؛ در نصب دستی باید همین کار را انجام دهید.',
    ),
    _FaqEntry(
      'اگر TUN وصل نمی‌شود چه کنم؟',
      'ioctl TUNSETIFF: operation not permitted — cap_net_admin+ep وجود ندارد یا ماژول tun بارگذاری نشده (getcap و /dev/net/tun را بررسی کنید). sudo: a password is required — /etc/sudoers.d/onebox وجود ندارد یا مسیر ابزارها با قانون مطابقت ندارد. nft/resolvectl not found — nftables و systemd را نصب کنید یا از حالت Proxy استفاده کنید.',
    ),
    _FaqEntry(
      'چگونه OneBox را حذف کنیم؟',
      'با مدیر بسته (sudo pacman -R onebox، sudo apt remove onebox، sudo dnf remove onebox) یا برای .run دستور onebox-uninstall (یا ./OneBox-...run --uninstall). بسته‌ها و .run فایل /etc/sudoers.d/onebox را حذف می‌کنند؛ داده‌های کاربر هنگام حذف بسته پاک نمی‌شوند.',
    ),
    _FaqEntry(
      'آیا برنامه آمار جمع‌آوری می‌کند یا حساب کاربری می‌خواهد؟',
      'خیر. حساب، تبلیغات، تحلیل و تله‌متری وجود ندارد؛ درخواست‌های شبکه فقط به اشتراک‌ها/سرورهای انتخاب‌شده و آینه‌های فایل‌های geo ارسال می‌شوند.',
    ),
    _FaqEntry(
      "چگونه اشتراک یا سرور اضافه کنم؟",
      "اشتراک: زبانه «سرورها» ← «افزودن» ← پیوند https:// را جای‌گذاری کنید، کد QR را اسکن کنید، فایل انتخاب کنید یا JSON/base64 را جای‌گذاری کنید. سرور تکی: پیوند vless://، vmess://، trojan://، ss://، socks:// یا hysteria2:// را در همان فیلد جای‌گذاری کنید. پیکربندی JSON کامل نیز پذیرفته می‌شود یا سرور را با آیکون JSON ویرایش کنید. پس از افزودن، سرور را انتخاب و «اتصال» را بزنید.",
    ),
    _FaqEntry(
      "کدام حالت را انتخاب کنم: TUN، Proxy یا TUN + Proxy؟",
      "TUN همه ترافیک دستگاه را از رابط onebox0 عبور می‌دهد (در لینوکس به CAP_NET_ADMIN و دسترسی sudo به ip/nft/resolvectl نیاز دارد). Proxy یک SOCKS5 محلی روی 127.0.0.1:10808 راه می‌اندازد و به root نیاز ندارد — مناسب AppImage و برنامه‌های خاص. TUN + Proxy هر دو را فعال می‌کند. حالت در اتصال بعدی اعمال می‌شود.",
    ),
    _FaqEntry(
      "VPN وصل است اما اینترنت کار نمی‌کند. چه کنم؟",
      "تاریخ انقضا و محدودیت ترافیک اشتراک را بررسی کنید، سرور یا حالت دیگری (مثلاً Proxy به‌جای TUN) را امتحان کنید، Kill Switch را بررسی کنید (در قطع تونل اینترنت را مسدود می‌کند)، گزارش‌ها را در «تنظیمات ← عیب‌یابی ← گزارش‌ها» ببینید، در لینوکس مجوزهای TUN و وجود nft/resolvectl را بررسی کنید و از درست بودن تاریخ و ساعت سیستم مطمئن شوید.",
    ),
    _FaqEntry(
      "چرا برخی سایت‌ها یا برنامه‌ها باز نمی‌شوند؟",
      "مطمئن شوید سرور کار می‌کند و توسط ارائه‌دهنده یا منطقه محدود نشده است. تنظیم «مسدودسازی تبلیغات» را بررسی کنید — ممکن است دامنه‌های لازم را تحت تأثیر قرار دهد. «مسیرهای مستثنا» را بررسی کنید: زیرشبکه‌های آن از VPN عبور نمی‌کنند. نوع IP (IPv4/IPv6) یا سرور را عوض کنید.",
    ),
    _FaqEntry(
      "چرا سرعت کم یا پینگ زیاد است؟",
      "سرعت به سرور، فاصله و بار شبکه بستگی دارد. «Ping» را بزنید و سرور با کمترین تأخیر را انتخاب کنید، پروتکل یا سرور نزدیک‌تر را امتحان کنید، MTU تونل (معمولاً 1420–1500) را بررسی کنید، MUX را روشن/خاموش کنید، تعداد اتصال‌های موازی را تغییر دهید و قطعه‌سازی TLS را بررسی کنید.",
    ),
    _FaqEntry(
      "چرا ping خط تیره نشان می‌دهد؟",
      "Ping تأخیر را از طریق یک xray محلی موقت اندازه می‌گیرد. خط تیره یعنی سرور به روش انتخاب‌شده (GET/HEAD/TCP/ICMP) پاسخ نداده یا زمان تمام شده است. روش ping دیگر، افزایش زمان انتظار یا سرور دیگر را امتحان کنید؛ ICMP اغلب روی سرورها مسدود است.",
    ),
    _FaqEntry(
      "مسدودسازی تبلیغات چگونه کار می‌کند؟",
      "هنگام اتصال، قوانین دامنه‌های تبلیغاتی و ردیابی به مسیریابی اضافه و در هسته xray مسدود می‌شوند. تنظیم در اتصال بعدی اعمال می‌شود؛ ممکن است برای برخی سایت‌ها نیاز به غیرفعال کردن آن باشد.",
    ),
    _FaqEntry(
      "MTU، MUX، قطعه‌سازی TLS و مسیرهای مستثنا یعنی چه؟",
      "MTU حداکثر اندازه بسته تونل است؛ MUX چند اتصال را در یک کانال چندگانه می‌کند (VLESS/VMess/Trojan)؛ قطعه‌سازی TLS دست‌دادن TLS را برای دور زدن DPI تقسیم می‌کند؛ مسیرهای مستثنا زیرشبکه‌های CIDR هستند که مستقیم و خارج از VPN می‌روند (شبکه محلی، چاپگرها، خدمات بانکی).",
    ),
    _FaqEntry(
      "چرا اندروید VPN را در پس‌زمینه می‌بندد؟",
      "اندروید برای صرفه‌جویی باتری کار پس‌زمینه را محدود می‌کند. اجازه اجرای پس‌زمینه برای OneBox را بدهید، بهینه‌سازی باتری را غیرفعال کنید و «اتصال خودکار» و «اجرای خودکار هنگام روشن شدن» را فعال کنید. اعلان دائمی VPN به سیستم کمک می‌کند اتصال را حفظ کند.",
    ),
    _FaqEntry(
      "چرا اشتراک به‌روز نمی‌شود یا می‌گوید قالب شناسایی نشد؟",
      "پیوند باید با https:// شروع شود، سرور اشتراک در دسترس و اشتراک منقضی نشده باشد. برخی پنل‌ها User-Agent خاص می‌خواهند (در بخش «اشتراک‌ها» تنظیم می‌شود). برای افزودن دستی پیوندهای vless://، vmess://، trojan://، ss://، socks://، hysteria2://، JSON یا base64 پذیرفته می‌شوند؛ بررسی کنید رشته بریده نشده و JSON معتبر است.",
    ),
    _FaqEntry(
      "چگونه پیکربندی‌ها را به اشتراک بگذارم یا از دستگاه دیگر وارد کنم؟",
      "در منوی سرورها و اشتراک‌ها «اشتراک‌گذاری» (کد QR و متن) و «وارد کردن» (اسکن QR با دوربین یا تصویر از گالری، فایل یا کلیپ‌بورد) موجود است. در لینوکس و ویندوز به‌جای دوربین تصویر حاوی کد QR انتخاب می‌شود. می‌توانید پیکربندی‌های انتخابی را در فایل ذخیره و در دستگاه دیگر وارد کنید.",
    ),
    _FaqEntry(
      "آیا OneBox امن است و ترافیک من را ثبت می‌کند؟",
      "OneBox یک کلاینت متن‌باز در GitHub است. ترافیک را از سرورهای خود عبور نمی‌دهد و داده‌ای به اشخاص ثالث نمی‌فرستد. گزارش برنامه به‌صورت محلی برای عیب‌یابی ذخیره می‌شود؛ ترافیک از سرور VPN انتخاب‌شده شما عبور می‌کند که مالک آن مسئول است.",
    ),
    _FaqEntry(
      "چرا Windows SmartScreen درباره فایل هشدار می‌دهد؟",
      "نسخه‌های ویندوز با گواهی پولی امضا نشده‌اند، بنابراین SmartScreen «ناشر ناشناس» را نشان می‌دهد. «اطلاعات بیشتر» ← «اجرا در هر صورت» را بزنید. فایل‌ها را فقط از صفحه Releases مخزن رسمی دانلود کنید.",
    ),
    _FaqEntry(
      "چگونه OneBox را به‌روز کنم؟",
      "فایل جدید را از صفحه Releases دانلود کنید: APK برای اندروید، .deb/.rpm/بسته Arch/.run/AppImage برای لینوکس، setup.exe یا zip برای ویندوز. تنظیمات و اشتراک‌ها حفظ می‌شوند. در لینوکس بسته را با مدیر بسته به‌روز یا .run را دوباره نصب کنید.",
    ),
    _FaqEntry(
      "آیا می‌توانم یک پیکربندی را روی چند دستگاه استفاده کنم؟",
      "OneBox حساب کاربری ندارد و تعداد دستگاه‌ها را محدود نمی‌کند. محدودیت را سرور VPN یا اشتراک شما تعیین می‌کند (سقف اتصال هم‌زمان/IP). اگر سرور اجازه دهد، می‌توانید پیکربندی را روی گوشی و کامپیوتر وارد کنید.",
    ),
    _FaqEntry(
      "چرا پس از قطع اتصال اینترنت قطع شد یا قوانین باقی ماند؟",
      "در قطع عادی OneBox مسیرها، ip rule، DNS و جدول nftables را حذف می‌کند. اگر فرآیند به‌طور غیرمنتظره بسته شود، قوانین ممکن است بمانند: در لینوکس دستی حذف کنید (sudo ip rule del priority 100 lookup 100، sudo nft delete table inet onebox). اگر Kill Switch باعث قطع شده، آن را خاموش و دوباره وصل شوید.",
    ),
    _FaqEntry(
      "چگونه زبان، پوسته یا اندازه متن را تغییر دهم؟",
      "«تنظیمات» ← «ظاهر»: پوسته (سیستم، روشن، تیره، سبز، AMOLED)، اندازه متن، زبان رابط و کلید انیمیشن‌ها.",
    ),
    _FaqEntry(
      "چگونه گزارش جمع کنم و خطا را گزارش دهم؟",
      "«تنظیمات» ← «عیب‌یابی» ← «اشتراک‌گذاری گزارش‌ها» — برنامه فایل متنی گزارش را می‌سازد. در لینوکس و ویندوز پنجره ذخیره فایل باز می‌شود و در اندروید منوی اشتراک‌گذاری. آن را به issue در GitHub پیوست کنید و مراحل، نسخه برنامه و سیستم‌عامل را بنویسید.",
    ),
  ],
  'zh': [
    _FaqEntry(
      'Linux 上的 OneBox 需要 root 权限吗？',
      'Proxy 模式和界面不需要。TUN 和 Kill Switch 需要为 OneBox 授予 CAP_NET_ADMIN，并需要 root 权限运行 ip、nft 和 resolvectl。Arch、Debian/Ubuntu、Fedora/RHEL/openSUSE 包以及通过 sudo 运行的 .run 会自动配置；普通用户运行的 .run 和 AppImage 需要手动设置。',
    ),
    _FaqEntry(
      '安装软件包后 TUN 权限会自动配置吗？',
      '会，适用于 .deb、Arch 包、.rpm 以及通过 sudo 运行的 .run。安装时会执行 setcap cap_net_admin+ep /opt/onebox/onebox，创建 /opt/onebox/privbin/* 中的 sudo 包装器和 /etc/sudoers.d/onebox 规则。普通用户的 .run 和 AppImage 不会，需要手动设置（参见仓库中的 FAQ.md）。',
    ),
    _FaqEntry(
      '为什么不直接以 root 运行全部程序？',
      '可以，但没必要：界面和 xray 会获得不必要的权限。OneBox 只给 Flutter 二进制授予 capability，并通过范围很窄的 sudo 包装器执行网络命令。xray 作为同一用户的子进程运行，并以 fd 3 接收 TUN 文件描述符。',
    ),
    _FaqEntry(
      '为什么 xray 是单独的二进制而不是内嵌？',
      '这样可以独立于 Flutter 和 Go 核心更新 xray，也方便针对不同平台构建。OneBox 会向 xray 传递临时 JSON 配置，并在 TUN 模式下传递隧道文件描述符。',
    ),
    _FaqEntry(
      '设置、订阅和日志存储在哪里？',
      '在应用数据目录中：Linux 为 ~/.local/share/com.strela.onebox/data（settings.json、profiles.json、user_config.json、logs.log、xray/geo*.dat 缓存），Android 为应用私有目录，Windows 为应用 %APPDATA% 目录。数据不会发送到 OneBox 服务器。',
    ),
    _FaqEntry(
      '为什么首次连接时会下载 geoip.dat 和 geosite.dat？',
      '为了减小 APK 和软件包体积，它们没有打包在内。核心会在需要时从镜像下载并缓存在数据目录旁；无网络时使用不含 geo 列表的规则。',
    ),
    _FaqEntry(
      '如何关闭动画？',
      '「设置」→「外观」→「动画」。开关保存在 settings.json 中，会关闭气泡、连接按钮、标签页、卡片和指示器的动画。',
    ),
    _FaqEntry(
      '为什么底部菜单有三个气泡？',
      '它用于在三个标签页之间导航：未选中的标签显示轮廓图标，选中的标签显示填充图标并展开带文字的胶囊。没有背景气泡或连接按钮周围的轨道。',
    ),
    _FaqEntry(
      '通过 Proxy 的 ping 如何工作？',
      '为了测量延迟，核心会临时启动一个带本地 SOCKS 入口（随机空闲端口）的独立 xray，并通过它发送 HTTP/TCP 请求；检查完成后会删除进程和临时配置。',
    ),
    _FaqEntry(
      'Linux 上的 Kill Switch 做什么？',
      '创建 nftables 表 inet onebox，对 output 使用 drop 策略，只允许 loopback、通过 onebox0 的流量、established/related 连接和 VPN 服务器地址。断开连接时会删除该表。',
    ),
    _FaqEntry(
      '为什么会出现 liburl_launcher_linux_plugin.so 错误？',
      'Flutter 设置 RUNPATH=\$ORIGIN/lib。给二进制添加 file capability 后，内核会启用 secure-execution 模式，ld.so 不再按 \$ORIGIN 查找库。软件包会用 patchelf 设置绝对路径 RUNPATH=/opt/onebox/lib；手动安装时也需要这样做。',
    ),
    _FaqEntry(
      'TUN 无法连接怎么办？',
      'ioctl TUNSETIFF: operation not permitted — 缺少 cap_net_admin+ep 或未加载 tun 模块（检查 getcap 和 /dev/net/tun）。sudo: a password is required — 缺少 /etc/sudoers.d/onebox 或工具路径与规则不一致。nft/resolvectl not found — 安装 nftables 和 systemd，或改用 Proxy 模式。',
    ),
    _FaqEntry(
      '如何卸载 OneBox？',
      '使用包管理器（sudo pacman -R onebox、sudo apt remove onebox、sudo dnf remove onebox），或对 .run 使用 onebox-uninstall（或 ./OneBox-...run --uninstall）。软件包和 .run 会删除 /etc/sudoers.d/onebox；卸载软件包不会删除用户数据。',
    ),
    _FaqEntry(
      '应用会收集统计信息或需要账号吗？',
      '不会。没有账号、广告、分析或遥测；网络请求仅发往所选订阅/服务器和 geo 文件镜像。',
    ),
    _FaqEntry(
      "如何添加订阅或服务器？",
      "订阅：服务器标签页 → 添加 → 粘贴 https:// 链接、扫描二维码、选择文件或粘贴 JSON/base64。单个服务器：在同一输入框粘贴 vless://、vmess://、trojan://、ss://、socks:// 或 hysteria2:// 链接。也可以粘贴完整 JSON 配置或通过 JSON 图标编辑服务器。导入后选择服务器并点击连接。",
    ),
    _FaqEntry(
      "应该选择哪种模式：TUN、Proxy 还是 TUN + Proxy？",
      "TUN 将设备全部流量通过 onebox0 接口转发（Linux 上需要 CAP_NET_ADMIN 以及对 ip/nft/resolvectl 的 sudo 权限）。Proxy 启动本地 SOCKS5 服务 127.0.0.1:10808，不需要 root，适合 AppImage 和单个应用。TUN + Proxy 同时启用隧道和本地代理。模式在下次连接时生效。",
    ),
    _FaqEntry(
      "VPN 已连接但没有网络怎么办？",
      "检查订阅是否过期及流量限制，尝试其他服务器或模式（例如用 Proxy 代替 TUN），检查 Kill Switch（隧道断开时会阻断网络），查看 设置 → 诊断 → 日志，Linux 上检查 TUN 权限和 nft/resolvectl 是否可用，并确认系统日期时间正确。",
    ),
    _FaqEntry(
      "为什么部分网站或应用打不开？",
      "确认服务器可用且未被运营商或地区限制。检查“屏蔽广告”设置，它可能影响需要的域名。检查“排除路由”：匹配的子网会绕过 VPN。尝试更改 IP 类型（IPv4/IPv6）或切换服务器。",
    ),
    _FaqEntry(
      "为什么速度慢或延迟高？",
      "速度取决于服务器、距离和网络负载。点击 Ping 选择延迟最低的服务器，尝试其他协议或较近的服务器，检查隧道 MTU（通常 1420–1500），开关 MUX，调整并行连接数并检查 TLS 分片。",
    ),
    _FaqEntry(
      "为什么 ping 显示“—”？",
      "Ping 通过临时本地 xray 测量延迟。显示“—”表示服务器未响应所选方法（GET/HEAD/TCP/ICMP）或请求超时。请尝试其他 ping 方法、增加超时或更换服务器；服务器通常会屏蔽 ICMP。",
    ),
    _FaqEntry(
      "屏蔽广告如何工作？",
      "连接时会在路由中添加广告和追踪域名的规则，并在 xray 核心层屏蔽。该设置在下一次连接时生效；某些网站可能需要关闭此功能。",
    ),
    _FaqEntry(
      "MTU、MUX、TLS 分片和排除路由是什么意思？",
      "MTU 是隧道数据包最大大小；MUX 将多个连接复用到同一通道（VLESS/VMess/Trojan）；TLS 分片拆分 TLS 握手以绕过 DPI；排除路由是不经过 VPN、直接连接的 CIDR 子网（局域网、打印机、银行服务）。",
    ),
    _FaqEntry(
      "为什么 Android 会在后台关闭 VPN？",
      "Android 为省电会限制后台运行。请允许 OneBox 后台运行，关闭该应用的电池优化，并开启“自动连接”和“开机自启”。常驻 VPN 通知有助于系统保持连接。",
    ),
    _FaqEntry(
      "为什么订阅无法更新或提示无法识别格式？",
      "链接必须以 https:// 开头，订阅服务器必须可访问且订阅未过期。部分面板需要特定的 User-Agent（在“订阅”设置中配置）。手动导入支持 vless://、vmess://、trojan://、ss://、socks://、hysteria2:// 链接、JSON 或 base64；请确认字符串未被截断且 JSON 有效。",
    ),
    _FaqEntry(
      "如何分享配置或从其他设备导入？",
      "在服务器和订阅菜单中可使用“分享”（二维码和文本）和“导入”（相机扫码或相册图片、文件或剪贴板）。在 Linux 和 Windows 上通过选择二维码图片代替相机。也可以将所选配置导出为文件，再在另一台设备导入。",
    ),
    _FaqEntry(
      "OneBox 安全吗？会记录我的流量吗？",
      "OneBox 是 GitHub 上的开源客户端。它不会通过自己的服务器转发流量，也不会向第三方发送数据。应用日志仅保存在本地用于诊断；流量通过你选择的 VPN 服务器，该服务器由其所有者负责。",
    ),
    _FaqEntry(
      "为什么 Windows SmartScreen 会警告该文件？",
      "Windows 版本没有使用付费证书签名，因此 SmartScreen 会显示“未知发布者”。点击“更多信息”→“仍要运行”。请只从官方仓库的 Releases 页面下载文件。",
    ),
    _FaqEntry(
      "如何更新 OneBox？",
      "从 Releases 页面下载最新文件：Android 用 APK，Linux 用 .deb/.rpm/Arch 包/.run/AppImage，Windows 用 setup.exe 或 zip。设置和订阅会保留。Linux 上可用包管理器更新或重新安装 .run。",
    ),
    _FaqEntry(
      "一个配置可以在多台设备上使用吗？",
      "OneBox 不需要账号，也不限制设备数量。限制由你的 VPN 服务器或订阅决定（同时连接数/IP 限制）。如果服务器允许多设备，可将配置导入手机和电脑。",
    ),
    _FaqEntry(
      "断开后为什么断网或残留规则？",
      "正常断开时 OneBox 会删除路由、ip rule、DNS 和 nftables 表。若进程异常退出，规则可能残留：Linux 上可手动删除（sudo ip rule del priority 100 lookup 100，sudo nft delete table inet onebox）。若是 Kill Switch 导致断网，请关闭后重新连接。",
    ),
    _FaqEntry(
      "如何更改语言、主题或文字大小？",
      "设置 → 外观：主题（系统、浅色、深色、绿色、AMOLED）、文字大小、界面语言和动画开关。",
    ),
    _FaqEntry(
      "如何收集日志并报告问题？",
      "设置 → 诊断 → 分享日志，应用会生成包含日志的文本文件。Linux 和 Windows 会打开保存文件对话框，Android 会打开系统分享菜单。请将其附加到 GitHub issue，并描述操作步骤、应用版本和操作系统。",
    ),
  ],
};

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key, required this.app, required this.onClose});
  final AppState app;
  final VoidCallback onClose;

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.app.s;
    final colors = context.suiColors;
    final allEntries = _faq[s.languageCode] ?? _faq['en']!;
    final q = _query.trim().toLowerCase();
    final searching = q.isNotEmpty;
    final entries = searching
        ? allEntries
              .where(
                (e) =>
                    e.question.toLowerCase().contains(q) ||
                    e.answer.toLowerCase().contains(q),
              )
              .toList()
        : allEntries;
    return SettingsScaffold(
      title: s.faq,
      onClose: widget.onClose,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.faqHint,
              style: context.suiTheme.textStyles.footnote2.copyWith(
                color: colors.onSurfaceContainerVariant,
              ),
            ),
            const SizedBox(height: 12),
            SuiTextField(
              controller: _search,
              placeholder: s.faqSearch,
              onChanged: (v) => setState(() => _query = v),
              leading: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: SuiIcon(
                  SuiIcons.search,
                  size: 20,
                  color: colors.onSurfaceContainerVariant,
                ),
              ),
              trailing: _query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      },
                      icon: SuiIcon(
                        SuiIcons.close,
                        size: 20,
                        color: colors.onSurfaceContainerVariant,
                      ),
                    ),
            ),
            const SizedBox(height: 16),
            if (entries.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Text(
                  s.faqNoResults,
                  textAlign: TextAlign.center,
                  style: context.suiTheme.textStyles.body2.copyWith(
                    color: colors.onSurfaceContainerVariant,
                  ),
                ),
              )
            else
              for (var i = 0; i < entries.length; i++) ...[
                _FaqTile(
                  key: ValueKey('$i-${entries[i].question}-$searching'),
                  entry: entries[i],
                  initiallyOpen: searching,
                ),
                if (i != entries.length - 1) const SizedBox(height: 10),
              ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _FaqTile extends StatefulWidget {
  const _FaqTile({super.key, required this.entry, this.initiallyOpen = false});
  final _FaqEntry entry;
  final bool initiallyOpen;

  @override
  State<_FaqTile> createState() => _FaqTileState();
}

class _FaqTileState extends State<_FaqTile> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final styles = context.suiTheme.textStyles;
    return SuiCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _open = !_open),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      widget.entry.question,
                      style: styles.headline2.copyWith(
                        color: colors.onSurfaceContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  AnimatedRotation(
                    turns: _open ? 0.25 : 0,
                    duration: Motion.of(const Duration(milliseconds: 180)),
                    child: SuiIcon(
                      SuiIcons.arrowRight,
                      size: 18,
                      color: colors.onSurfaceContainerVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
              child: Text(
                widget.entry.answer,
                style: styles.footnote2.copyWith(
                  color: colors.onSurfaceContainerVariant,
                  height: 1.45,
                ),
              ),
            ),
            crossFadeState: _open
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: Motion.of(const Duration(milliseconds: 180)),
            sizeCurve: Curves.easeOutCubic,
          ),
        ],
      ),
    );
  }
}
