export type FaqItem = {
  id: string;
  question: string;
  answer: string;
};

export type FaqCategory = {
  id: string;
  title: string;
  items: FaqItem[];
};

export const faqCategories: FaqCategory[] = [
  {
    id: "general",
    title: "Общее",
    items: [
      {
        id: "what-is",
        question: "Что такое OneBox и как им пользоваться?",
        answer:
          "OneBox — VPN-клиент для Android, Linux и Windows на ядре xray-core. Он поддерживает VLESS, VMess, Trojan, Shadowsocks, SOCKS и Hysteria2, подписки, JSON-конфиги, QR-импорт, режимы TUN/Proxy и Kill Switch.\n\nБыстрый старт: установите приложение → добавьте подписку или сервер (ссылкой, QR, файлом или JSON) → выберите сервер → нажмите «Подключиться».",
      },
      {
        id: "account",
        question: "Приложение собирает статистику или требует аккаунт?",
        answer:
          "Нет. Аккаунта, рекламы, аналитики и телеметрии нет; сетевые запросы идут только к выбранным подпискам/серверам и зеркалам geo-файлов.",
      },
      {
        id: "privacy",
        question: "Безопасен ли OneBox и хранит ли он логи моего трафика?",
        answer:
          "OneBox — открытый клиент с исходным кодом на GitHub. Он не проксирует трафик через свои серверы и не отправляет данные третьим лицам. Журнал приложения (logs.log) хранится локально и нужен для диагностики; трафик идёт напрямую через выбранный вами VPN-сервер. Ответственность за сервер и подписку несёт их владелец.",
      },
      {
        id: "protocols",
        question: "Какие протоколы поддерживаются?",
        answer:
          "VLESS, VMess, Trojan, Shadowsocks, SOCKS и Hysteria2. Транспорты и параметры (TLS, Reality, WebSocket, gRPC, MUX, фрагментация TLS) задаются в конфиге сервера или JSON-профиле.",
      },
      {
        id: "update",
        question: "Как обновить OneBox и где скачать новую версию?",
        answer:
          "Скачайте свежий файл со страницы Releases: APK для Android, .deb/.rpm/пакет Arch/.run/AppImage для Linux, setup.exe или zip для Windows. Настройки и подписки при обновлении сохраняются. На Linux обновите пакет через пакетный менеджер или переустановите .run.",
      },
      {
        id: "multi-device",
        question: "Можно ли использовать один конфиг на нескольких устройствах?",
        answer:
          "OneBox не требует аккаунта и не ограничивает число устройств. Ограничения задаёт ваш VPN-сервер или подписка (лимит одновременных подключений/IP). Если сервер разрешает несколько устройств, один и тот же конфиг можно импортировать на телефон и компьютер.",
      },
      {
        id: "windows-smartscreen",
        question: "Почему Windows SmartScreen или антивирус предупреждает о файле?",
        answer:
          "Сборки Windows не подписаны платным сертификатом, поэтому SmartScreen может показать предупреждение «Неизвестный издатель». Нажмите «Подробнее» → «Выполнить в любом случае». Скачивайте файлы только со страницы Releases официального репозитория.",
      },
      {
        id: "uninstall",
        question: "Как удалить OneBox?",
        answer:
          "Пакетным менеджером (sudo pacman -R onebox, sudo apt remove onebox, sudo dnf remove onebox) либо для .run — onebox-uninstall (или ./OneBox-...run --uninstall). Пакеты и .run удаляют /etc/sudoers.d/onebox; данные пользователя при удалении пакета не затрагиваются.",
      },
    ],
  },
  {
    id: "connection",
    title: "Подключение и серверы",
    items: [
      {
        id: "add-server",
        question: "Как добавить подписку или сервер?",
        answer:
          "Подписка: вкладка «Серверы» → «Добавить» → вставьте https://-ссылку, отсканируйте QR-код, выберите файл или вставьте JSON/base64.\n\nОтдельный сервер: вставьте ссылку vless://, vmess://, trojan://, ss://, socks:// или hysteria2:// в то же поле. JSON-конфиг можно вставить целиком или отредактировать сервер через иконку JSON.\n\nНа Linux и Windows QR-код импортируется из изображения (камера недоступна), а файлы выбираются через системный диалог. После импорта выберите сервер в списке и нажмите «Подключиться». Дубликаты серверов пропускаются.",
      },
      {
        id: "mode",
        question: "Какой режим выбрать: TUN, Proxy или TUN + Proxy?",
        answer:
          "TUN — весь трафик устройства идёт через виртуальный интерфейс onebox0. Подходит для большинства задач; на Linux требует прав CAP_NET_ADMIN и sudo-доступа к ip/nft/resolvectl.\n\nProxy — OneBox поднимает локальный SOCKS5 на 127.0.0.1:10808, трафик идут только приложения, настроенные на этот прокси. Не требует root-прав и удобен на Linux/AppImage.\n\nTUN + Proxy — одновременно туннель для всего трафика и локальный прокси-порт. Режим применяется при следующем подключении.",
      },
      {
        id: "no-internet",
        question: "VPN подключён, но интернет не работает. Что делать?",
        answer:
          "1. Проверьте срок действия подписки и лимит трафика на сервере.\n2. Попробуйте другой сервер или режим (например, Proxy вместо TUN).\n3. Проверьте Kill Switch: при проблемах с сервером он блокирует весь интернет.\n4. Посмотрите «Настройки» → «Диагностика» → «Логи» и нажмите «Поделиться логами».\n5. На Linux проверьте права TUN и наличие nft/resolvectl.\n6. Убедитесь, что системные дата и время верны — иначе TLS-соединение с сервером не установится.",
      },
      {
        id: "some-sites",
        question: "Почему не открываются отдельные сайты или приложения?",
        answer:
          "Убедитесь, что выбранный сервер работает и не ограничен провайдером/регионом. Проверьте настройку «Блокировать рекламу» — иногда она затрагивает нужные домены. Проверьте «Исключённые маршруты»: если нужная подсеть туда попала, она идёт мимо VPN. Попробуйте сменить тип IP (IPv4/IPv6) или сервер.",
      },
      {
        id: "ping-dash",
        question: "Почему ping показывает «—» или не измеряется?",
        answer:
          "Ping проверяет задержку через временный локальный xray. «—» означает, что сервер не ответил на выбранный метод (GET/HEAD/TCP/ICMP) или запрос превысил тайм-аут. Попробуйте другой метод ping, увеличить тайм-аут или выбрать другой сервер. ICMP часто блокируется на стороне сервера.",
      },
      {
        id: "kill-switch",
        question: "Что делает Kill Switch?",
        answer:
          "Kill Switch блокирует интернет, пока VPN не подключён или соединение оборвалось, чтобы трафик не ушёл напрямую. На Linux создаётся nftables-таблица inet onebox с политикой drop для output; разрешены только loopback, трафик через onebox0, established/related соединения и адрес VPN-сервера. При отключении таблица удаляется.",
      },
      {
        id: "ads",
        question: "Как работает блокировка рекламы?",
        answer:
          "При подключении в маршрутизацию добавляются правила для рекламных и трекинговых доменов, которые блокируются на уровне ядра xray. Настройка применяется при следующем подключении; для отдельных сайтов может потребоваться отключить её.",
      },
      {
        id: "android-background",
        question: "Почему Android закрывает VPN в фоне?",
        answer:
          "Система может ограничивать фоновую работу для экономии батареи. В настройках Android разрешите OneBox работу в фоне и отключите оптимизацию батареи для приложения, а также включите «Автоподключение» / «Автозапуск при загрузке». Постоянное уведомление VPN-сервиса помогает системе не выгружать соединение.",
      },
    ],
  },
  {
    id: "subscriptions",
    title: "Подписки и импорт",
    items: [
      {
        id: "update-error",
        question: "Почему не обновляется подписка или появляется ошибка сети?",
        answer:
          "Проверьте: ссылка начинается с https:// (незащищённые http:// не принимаются); сервер подписки доступен и не блокирует запросы; срок действия подписки не истёк; в настройках подписок задан подходящий User-Agent; попробуйте обновить вручную или изменить интервал автообновления.",
      },
      {
        id: "format-error",
        question: "Почему пишет «Не удалось распознать формат» или «Новых серверов не найдено»?",
        answer:
          "OneBox принимает ссылки на серверы (vless://, vmess://, trojan://, ss://, socks://, hysteria2://), JSON-конфиг или base64-строку со списком ссылок. Если формат не распознан — проверьте, что ссылка полная и не обрезана; для JSON убедитесь, что он валидный. Если все серверы уже есть в списке, приложение сообщит, что новых серверов нет.",
      },
      {
        id: "share",
        question: "Как поделиться конфигами или импортировать их с другого устройства?",
        answer:
          "В меню серверов/подписок доступны «Поделиться» (QR-код и текст) и «Импортировать» (QR-код камерой, изображение из галереи, файл или буфер обмена). Также можно экспортировать выбранные конфиги в файл и импортировать его на другом устройстве.",
      },
      {
        id: "edit-json",
        question: "Как отредактировать сервер вручную?",
        answer:
          "В списке серверов нажмите маленькую иконку редактирования JSON — откроется отдельный экран JSON-редактора. После сохранения конфиг проверяется; при ошибке показывается сообщение и изменения не применяются.",
      },
    ],
  },
  {
    id: "speed",
    title: "Скорость, DNS и маршрутизация",
    items: [
      {
        id: "slow",
        question: "Почему низкая скорость или высокий пинг?",
        answer:
          "Скорость зависит от VPN-сервера, расстояния до него, загрузки канала и протокола. Нажмите «Ping» в списке серверов и выберите сервер с минимальной задержкой; попробуйте другой протокол или сервер рядом; проверьте MTU туннеля (обычно 1420–1500); включите/отключите MUX; измените число параллельных соединений; проверьте фрагментацию TLS.",
      },
      {
        id: "network-settings",
        question: "Что означают MTU, MUX, фрагментация TLS и исключённые маршруты?",
        answer:
          "MTU — максимальный размер пакета туннеля; слишком большой вызывает фрагментацию и потерю пакетов, слишком маленький снижает скорость.\n\nMUX — мультиплексирование нескольких соединений в один канал (VLESS/VMess/Trojan); уменьшает накладные расходы, но не всегда подходит провайдеру.\n\nФрагментация TLS — дробление TLS-хендшейка для обхода DPI; помогает в сетях с блокировками, но может замедлять соединение.\n\nИсключённые маршруты — CIDR-подсети, которые должны идти напрямую, мимо VPN (локальная сеть, принтеры, банковские сервисы).",
      },
      {
        id: "after-disconnect",
        question: "Почему после отключения пропал интернет или остались правила?",
        answer:
          "При штатном отключении OneBox удаляет маршруты, правила ip rule, DNS-настройки и nftables-таблицу. Если процесс завершился аварийно, правила могут остаться: на Linux удалите их вручную (sudo ip rule del priority 100 lookup 100, sudo nft delete table inet onebox). Если интернет пропал из-за Kill Switch, отключите его и переподключитесь.",
      },
      {
        id: "dns",
        question: "Почему DNS работает неправильно или сайты открываются по старому адресу?",
        answer:
          "В TUN-режиме OneBox настраивает DNS через resolvectl на интерфейсе onebox0 (1.1.1.1, 8.8.8.8, domain ~.). Если в системе несколько DNS-менеджеров или resolvectl недоступен, DNS может не переключиться. Проверьте resolvectl status, настройте DNS вручную или используйте Proxy-режим.",
      },
      {
        id: "ping-proxy",
        question: "Как работает ping через Proxy?",
        answer:
          "Для проверки задержки ядро временно поднимает отдельный xray с локальным SOCKS-inbound на свободном порту и делает HTTP/TCP-запрос через него; после проверки процесс и временный конфиг удаляются.",
      },
    ],
  },
  {
    id: "linux",
    title: "Linux и права TUN",
    items: [
      {
        id: "linux-root",
        question: "Нужны ли root-права для работы OneBox на Linux?",
        answer:
          "Нет для Proxy-режима и интерфейса. Для режима TUN и Kill Switch нужны две вещи: CAP_NET_ADMIN у процесса OneBox (чтобы открыть /dev/net/tun и выполнить TUNSETIFF) и root-доступ к ip, nft и resolvectl (чтобы настроить интерфейс onebox0, policy routing, DNS и nftables).\n\nВ пакетах Arch, Debian/Ubuntu, Fedora/RHEL/openSUSE и в .run, запущенном через sudo, права настраиваются автоматически. Для .run от обычного пользователя и AppImage нужна ручная настройка.",
      },
      {
        id: "linux-auto",
        question: "Права настроятся автоматически, если я скачаю пакет?",
        answer:
          "Да для .deb, Arch-пакета, .rpm или .run, запущенного через sudo. При установке выполняются setcap cap_net_admin+ep /opt/onebox/onebox, создаются sudo-обёртки /opt/onebox/privbin/* и правило /etc/sudoers.d/onebox.\n\nДля .run от обычного пользователя (установка в ~/.local/opt/onebox) и AppImage — нет, права нужно настроить вручную.",
      },
      {
        id: "linux-why-not-root",
        question: "Почему нельзя просто запустить всё от root?",
        answer:
          "Можно, но не нужно: GUI и xray получили бы лишние привилегии. OneBox выдаёт capability только Flutter-бинарю, а сетевые команды выполняет через узкие sudo-обёртки /opt/onebox/privbin/{ip,nft,resolvectl} с правилом /etc/sudoers.d/onebox. Сам xray запускается дочерним процессом от того же пользователя и получает готовый TUN-fd как fd 3.",
      },
      {
        id: "linux-run-root",
        question: "Как установить .run от root с настройкой TUN?",
        answer:
          "chmod +x OneBox-26.1.6-linux-installer.run\nsudo ./OneBox-26.1.6-linux-installer.run\n\nСкрипт создаст /opt/onebox, пропишет абсолютный RUNPATH=/opt/onebox/lib, выдаст cap_net_admin+ep и настроит /etc/sudoers.d/onebox. Проверка:\ngetcap /opt/onebox/onebox\nsudo visudo -cf /etc/sudoers.d/onebox",
      },
      {
        id: "linux-run-user",
        question: "Как настроить TUN для .run от обычного пользователя?",
        answer:
          "Проще переустановить от root: ~/.local/bin/onebox-uninstall && sudo ./OneBox-26.1.6-linux-installer.run.\n\nЛибо вручную (нужны patchelf и libcap):\nPREFIX=\"$HOME/.local/opt/onebox\"\nsudo patchelf --set-rpath \"$PREFIX/lib\" \"$PREFIX/onebox\"\nsudo setcap cap_net_admin+ep \"$PREFIX/onebox\"\nprintf '%s ALL=(root) NOPASSWD: /usr/bin/ip, /usr/bin/nft, /usr/bin/resolvectl\\n' \"$USER\" | sudo tee /etc/sudoers.d/onebox >/dev/null\nsudo chmod 0440 /etc/sudoers.d/onebox\n\nПроверьте, что обёртки $PREFIX/privbin/* указывают на реальные пути утилит (в некоторых дистрибутивах они в /usr/sbin).",
      },
      {
        id: "linux-appimage",
        question: "Как настроить TUN для AppImage?",
        answer:
          "AppImage монтируется через FUSE и не устанавливает файлы в систему, поэтому setcap на него не сработает. Проще использовать .deb/Arch/RPM или .run от root. Без root доступен Proxy-режим (127.0.0.1:10808).\n\nДля TUN распакуйте AppImage:\n./OneBox-26.1.6-x86_64.AppImage --appimage-extract\nPREFIX=\"$PWD/squashfs-root/usr/onebox\"\nsudo patchelf --set-rpath \"$PREFIX/lib\" \"$PREFIX/onebox\"\nsudo setcap cap_net_admin+ep \"$PREFIX/onebox\"\nprintf '%s ALL=(root) NOPASSWD: /usr/bin/ip, /usr/bin/nft, /usr/bin/resolvectl\\n' \"$USER\" | sudo tee /etc/sudoers.d/onebox >/dev/null\nsudo chmod 0440 /etc/sudoers.d/onebox\nPATH=\"$PREFIX/privbin:$PATH\" \"$PREFIX/onebox\"",
      },
      {
        id: "linux-tun-stack",
        question: "Как устроен Linux TUN и маршрутизация?",
        answer:
          "vpn_linux.go открывает /dev/net/tun (IFF_TUN | IFF_NO_PI), включает неблокирующий режим и отдаёт fd дочернему xray как fd 3. Затем настраиваются: ip link set onebox0 mtu <MTU> up и адреса 172.19.0.1/32, fd00::1/128; таблица 100 с default-маршрутом и ip rule priority 100 lookup 100; правила priority 50 в main для адреса VPN-сервера и исключённых CIDR; resolvectl dns onebox0 1.1.1.1 8.8.8.8 и domain ~.; Kill Switch через nftables inet onebox. При закрытии сессии всё удаляется.",
      },
      {
        id: "linux-error-tun",
        question: "TUN не подключается: ioctl TUNSETIFF: operation not permitted",
        answer:
          "У бинаря нет cap_net_admin+ep или ядро не загрузило модуль tun. Проверьте getcap /opt/onebox/onebox и ls -l /dev/net/tun. Для .run от пользователя и AppImage выполните ручную настройку прав.",
      },
      {
        id: "linux-error-lib",
        question: "Ошибка liburl_launcher_linux_plugin.so: cannot open shared object file",
        answer:
          "Flutter ставит RUNPATH=$ORIGIN/lib. Когда на бинарь добавляется file capability, ядро включает secure-execution mode, и ld.so перестаёт искать библиотеки по $ORIGIN. Пакеты прописывают абсолютный RUNPATH=/opt/onebox/lib через patchelf: sudo patchelf --set-rpath /opt/onebox/lib /opt/onebox/onebox.",
      },
      {
        id: "linux-error-sudo",
        question: "sudo: a password is required или nft/resolvectl: command not found",
        answer:
          "Нет /etc/sudoers.d/onebox, пути утилит не совпадают с правилом (в некоторых дистрибутивах они в /usr/sbin), либо не установлены nftables/systemd. Установите зависимости и проверьте правило через sudo visudo -cf /etc/sudoers.d/onebox. Как запасной вариант используйте Proxy-режим.",
      },
    ],
  },
  {
    id: "data-ui",
    title: "Данные и интерфейс",
    items: [
      {
        id: "storage",
        question: "Где хранятся настройки, подписки и логи?",
        answer:
          "В каталоге данных приложения. На Linux — ~/.local/share/com.strela.onebox/data (settings.json, profiles.json, user_config.json, logs.log, кэш xray/geo*.dat). На Android — приватный каталог приложения. На Windows — %APPDATA% приложения. Данные не отправляются на серверы OneBox.",
      },
      {
        id: "geo",
        question: "Почему при первом подключении скачиваются geoip.dat и geosite.dat?",
        answer:
          "Они не входят в APK/пакеты, чтобы уменьшить размер. Ядро лениво скачивает их с зеркал и кэширует рядом с данными; при отсутствии сети используются правила без geo-списков.",
      },
      {
        id: "animations",
        question: "Как отключить анимации?",
        answer:
          "«Настройки» → «Внешний вид» → «Анимации». Переключатель сохраняется в settings.json и отключает анимации пузырей, кнопки подключения, вкладок, карточек и индикаторов.",
      },
      {
        id: "bubbles",
        question: "Почему в нижнем меню три пузыря и свечение?",
        answer:
          "Это навигация по трём вкладкам: у невыбранной вкладки контурная иконка, у выбранной — закрашенная и раскрытая пилюля с подписью. Фоновых пузырей и орбит вокруг кнопки подключения нет.",
      },
      {
        id: "appearance",
        question: "Как сменить язык, тему или размер текста?",
        answer:
          "«Настройки» → «Внешний вид»: тема (системная, светлая, тёмная, зелёная, AMOLED), размер текста, язык интерфейса и переключатель анимаций.",
      },
    ],
  },
  {
    id: "diagnostics",
    title: "Диагностика",
    items: [
      {
        id: "xray-binary",
        question: "Почему xray — отдельный бинарь, а не встроен в приложение?",
        answer:
          "Так проще обновлять ядро xray независимо от Flutter/Go-ядра, а также использовать разные сборки под платформы. OneBox передаёт xray временный JSON-конфиг и (в TUN-режиме) файловый дескриптор туннеля.",
      },
      {
        id: "logs",
        question: "Как собрать логи и сообщить об ошибке?",
        answer:
          "«Настройки» → «Диагностика» → «Поделиться логами» — приложение сформирует текстовый файл с журналом. На Linux и Windows откроется диалог сохранения файла, на Android — меню «Поделиться». Приложите файл к issue на GitHub и опишите шаги, которые привели к ошибке, версию приложения и ОС.",
      },
    ],
  },
];

export const totalFaqCount = faqCategories.reduce(
  (sum, category) => sum + category.items.length,
  0,
);
