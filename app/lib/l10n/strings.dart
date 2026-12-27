// GENERATED from core/i18n Kotlin sources. Keep in sync with the Kotlin table.
import 'dart:math' as math;

enum AppLanguage {
  auto('auto'),
  ru('ru'),
  en('en'),
  fa('fa'),
  zh('zh');

  const AppLanguage(this.code);
  final String code;
  static AppLanguage fromCode(String? code) => AppLanguage.values.firstWhere(
    (e) => e.code == code,
    orElse: () => AppLanguage.auto,
  );
  static AppLanguage resolve(AppLanguage language, String? systemLang) {
    if (language != AppLanguage.auto) return language;
    switch ((systemLang ?? '').toLowerCase()) {
      case 'ru':
        return AppLanguage.ru;
      case 'fa':
        return AppLanguage.fa;
      case 'zh':
        return AppLanguage.zh;
      default:
        return AppLanguage.en;
    }
  }
}

const Map<String, String> _stringsRu = {
  'tabMain': 'Главная',
  'tabServer': 'Серверы',
  'tabSettings': 'Настройки',
  'statusStoppedTitle': 'Остановлен',
  'statusStoppedDescription': 'Трафик идёт напрямую, без VPN',
  'statusStartingTitle': 'Запуск…',
  'statusStartingDescription': 'Поднимаем VPN-туннель',
  'statusRunningTitle': 'VPN включён',
  'statusRunningDescription': 'Трафик защищён туннелем',
  'statusErrorTitle': 'Ошибка',
  'statusErrorDescription': 'Проверьте конфиг и поделитесь логами',
  'statusStoppedShort': 'Выкл',
  'statusStartingShort': 'Запуск',
  'statusRunningShort': 'Вкл',
  'statusErrorShort': 'Ошибка',
  'subscriptionServers': 'Серверы подписки',
  'starting': 'Запуск…',
  'connect': 'Подключиться',
  'disconnect': 'Отключиться',
  'retry': 'Повторить',
  'shareLogs': 'Поделиться логами',
  'logsChooser': 'Логи OneBox',
  'chooseSubscription': 'Выбрать подписку',
  'configMode': 'JSON-конфиг',
  'configModeHint': 'Используется вставленный JSON-конфиг. Выберите подписку, чтобы переключиться на серверы.',
  'connectionTimeLabel': 'Время подключения',
  'trafficSentLabel': 'Отправлено',
  'trafficReceivedLabel': 'Получено',
  'settingsHint': 'Изменения применяются сразу',
  'appearance': 'Внешний вид',
  'appearanceHint': 'Тема, размер текста и язык',
  'connectionHint': 'Режим трафика, реклама, автозапуск',
  'diagnosticsHint': 'Пинг и журнал приложения',
  'aboutHint': 'Версия, исходный код и связи',
  'faq': 'FAQ',
  'faqHint': 'Ответы на частые вопросы о работе OneBox',
  'connectionMode': 'Режим подключения',
  'connectionModeHint': 'Применяется при следующем подключении',
  'modeTun': 'TUN',
  'modeTunHint': 'Весь трафик через VPN-туннель',
  'modeProxy': 'Proxy',
  'modeProxyHint': 'Локальный прокси-порт, без туннеля',
  'modeTunPlusProxy': 'TUN + Proxy',
  'modeTunPlusProxyHint': 'Туннель плюс локальный прокси-порт',
  'themeTitle': 'Тема оформления',
  'themeDark': 'Тёмная',
  'themeLight': 'Светлая',
  'themeGreen': 'Зелёная',
  'themeAmoled': 'AMOLED чёрная',
  'sidebarHide': 'Скрыть панель',
  'sidebarShow': 'Показать панель',
  'themeSystemShort': 'Система',
  'textSize': 'Размер текста',
  'textSizeHint': 'Применяется ко всему интерфейсу',
  'textSizeSmall': 'Мелкий',
  'textSizeNormal': 'Обычный',
  'textSizeLarge': 'Крупный',
  'textSizeHuge': 'Очень крупный',
  'animations': 'Анимации',
  'animationsHint': 'Плавные переходы и анимации интерфейса',
  'language': 'Язык',
  'languageAuto': 'Авто (системный)',
  'languageRussian': 'Русский',
  'languageEnglish': 'English',
  'languagePersian': 'فارسی',
  'languageChinese': '中文',
  'languageHint': 'Авто — по системному языку устройства',
  'connection': 'Подключение',
  'blockAds': 'Блокировать рекламу',
  'blockAdsHint': 'Рекламные и трекинговые домены — при следующем подключении',
  'autoConnect': 'Автоподключение',
  'autoConnectHint': 'Запускать VPN при старте, если доступ уже разрешён',
  'autoConnectOnBoot': 'Автозапуск при загрузке',
  'autoConnectOnBootHint': 'Поднимать VPN после перезагрузки устройства',
  'killSwitch': 'Kill Switch',
  'killSwitchHint': 'Блокировать интернет, пока VPN не подключён',
  'network': 'Сеть',
  'networkHint': 'MTU, тип IP, фрагментация и MUX',
  'mtu': 'MTU туннеля',
  'mtuHint': 'Размер пакета туннеля, байты',
  'ipType': 'Тип IP',
  'ipTypeHint': 'Предпочтительное семейство адресов при разрешении доменов',
  'ipAuto': 'Авто',
  'ipv4': 'IPv4',
  'ipv6': 'IPv6',
  'fragmentation': 'Фрагментация TLS',
  'fragmentationHint':
      'Дробить TLS-хендшейк для обхода DPI (VLESS/VMess/Trojan)',
  'fragmentPackets': 'Фрагментируемые пакеты',
  'fragmentPacketsHint': 'tlshello или диапазон, например 1-3',
  'fragmentLength': 'Длина фрагмента',
  'fragmentLengthHint': 'Диапазон в байтах, например 100-200',
  'fragmentInterval': 'Интервал фрагмента',
  'fragmentIntervalHint': 'Пауза между фрагментами, мс, например 10-20',
  'mux': 'MUX',
  'muxHint': 'Мультиплексирование соединений (VLESS/VMess/Trojan)',
  'muxConcurrency': 'Параллельные соединения',
  'muxConcurrencyHint': 'Число TCP-соединений в одном mux-канале',
  'muxXudp': 'Параллельные UDP',
  'muxXudpHint': 'Число UDP-соединений (XUDP)',
  'advanced': 'Расширенные',
  'advancedHint': 'Тайм-аут простоя, лимиты соединений, логи и маршруты',
  'advancedConnections': 'Соединения',
  'idleTimeout': 'Тайм-аут простоя',
  'idleTimeoutHint':
      'Закрывать неактивные соединения, секунды (0 — без ограничения)',
  'maxTcpConnections': 'Максимум TCP-соединений',
  'maxTcpConnectionsHint':
      'Одновременных TCP в одном mux-канале (при включённом MUX)',
  'maxUdpConnections': 'Максимум UDP-соединений',
  'maxUdpConnectionsHint':
      'Одновременных UDP в одном mux-канале (при включённом MUX)',
  'logsStorage': 'Хранение логов',
  'logRetention': 'Срок хранения',
  'logRetentionHint': 'Сколько времени хранить записи журнала',
  'retentionForever': 'Бессрочно',
  'retention1d': '1 день',
  'retention3d': '3 дня',
  'retention7d': '7 дней',
  'retention14d': '14 дней',
  'retention30d': '30 дней',
  'excludedRoutes': 'Исключённые маршруты',
  'excludedRoutesHint':
      'IP-диапазоны (CIDR) вне туннеля, по одному в строке или через запятую',
  'excludedRoutesPlaceholder': '192.168.0.0/16\n10.0.0.0/8',
  'advancedApplyHint': 'Применяется при следующем подключении',
  'diagnostics': 'Диагностика',
  'logsHint': 'Помогут разобраться в ошибках подключения',
  'viewLogs': 'Посмотреть логи',
  'viewLogsHint': 'Консоль журнала приложения',
  'logsConsole': 'Логи',
  'logsConsoleEmpty': 'Журнал пуст',
  'logsSearch': 'Поиск по журналу',
  'logsFilterAll': 'Все',
  'logsNoMatches': 'Совпадений не найдено',
  'logsJumpToEnd': 'К концу журнала',
  'importLogs': 'Импортировать логи',
  'importLogsHint': 'Передать журнал файлом',
  'clearLogs': 'Очистить логи',
  'clearLogsHint': 'Удалить сохранённые записи',
  'logsCleared': 'Логи очищены',
  'logsSaved': 'Логи сохранены в файл',
  'logsSaveFailed': 'Не удалось сохранить логи',
  'about': 'О приложении',
  'aboutDescription': 'Открытый VPN-клиент на ядре xray для Android, Android TV, Linux и Windows: VLESS, VMess, Trojan, Shadowsocks, SOCKS и Hysteria2.',
  'githubProject': 'GitHub',
  'githubProjectHint': 'github.com/StrelaTech/onebox',
  'telegramChannel': 'Telegram',
  'telegramChannelHint': 't.me/StrelaTech',
  'licensesTitle': 'Лицензии open-source',
  'licensesHint': 'Код и библиотеки проекта',
  'licensesDescription': 'OneBox распространяется по лицензии GPL-3.0.\n\nxray-core (github.com/xtls/xray-core) — MPL-2.0: ядро VPN-подключений.\nquic-go (github.com/quic-go/quic-go) — MIT: транспорт HTTP/3 в Hysteria2.\nGo и golang.org/x/mobile — BSD-3-Clause: Go на Android.\nAndroidX, Jetpack Compose, Kotlin, Flutter (Google, JetBrains) — Apache-2.0.\nИконки — MIT.',
  'appVersion': 'Версия приложения',
  'coreVersion': 'Ядро xray',
  'activeSubscription': 'Активная подписка',
  'resetSettings': 'Сбросить всё',
  'resetSettingsHint': 'Удалить настройки, подписки и конфиг',
  'resetSettingsWarning': 'Будут удалены все настройки, подписки, серверы и конфигурация. Это действие нельзя отменить.',
  'resetSettingsConfirm': 'Я понимаю, что все данные будут удалены',
  'resetConfirmAction': 'Удалить всё',
  'resetDone': 'Настройки сброшены',
  'addedServers': 'Добавлено серверов: {0}',
  'noNewServers': 'Новых серверов не найдено: дубликаты или ошибка разбора',
  'unrecognizedInput':
      'Не удалось распознать формат: вставьте ссылки, JSON или base64',
  'allSubscriptions': 'Все подписки',
  'subscriptionsServersBadge': 'подп. {0} · серв. {1}',
  'importAction': 'Импортировать',
  'active': 'активна',
  'showServers': 'Показать список серверов',
  'hideServers': 'Скрыть список серверов',
  'noServersInSubscription': 'В подписке пока нет серверов',
  'noSubscriptions': 'Подписок пока нет',
  'noSubscriptionsHint': 'Импортируйте подписку',
  'deleteSubscription': 'Удалить подписку {0}',
  'refreshSubscription': 'Обновить подписку',
  'subscriptionSettings': 'Подписки',
  'subscriptionSettingsHint': 'Обновление, сортировка серверов и User-Agent',
  'userAgent': 'User-Agent',
  'userAgentHint': 'Заголовок запросов к серверам подписок',
  'pretendHapp': 'Маскироваться под Happ',
  'pretendHappHint': 'UA Happ/3.26.1, X-App-Version 3.26.1 и обязательный X-HWID в запросах подписок',
  'serverSort': 'Сортировка серверов',
  'serverSortHint': 'Порядок серверов в списке подписки',
  'sortSubscription': 'Как в подписке',
  'sortPing': 'По пингу',
  'sortName': 'По имени',
  'updateInterval': 'Интервал обновления',
  'updateIntervalHint':
      'Интервал по умолчанию (6 ч); интервал провайдера имеет приоритет',
  'intervalNever': 'Никогда',
  'interval30m': '30 минут',
  'interval60m': '60 минут',
  'interval2h': '2 часа',
  'interval6h': '6 часов',
  'interval12h': '12 часов',
  'interval24h': '24 часа',
  'shareSubscriptions': 'Поделиться',
  'shareSubscriptionsHint': 'QR-код со всеми подписками и конфигами',
  'shareDialogTitle': 'Поделиться подписками',
  'shareQrHint': 'Отсканируйте код в OneBox на другом устройстве',
  'shareQrTooLarge': 'Слишком много данных для одного QR-кода',
  'shareEmpty': 'Нет подписок для обмена',
  'shareScanAction': 'Сканировать QR-код',
  'shareScanPrompt': 'Наведите камеру на QR-код OneBox',
  'shareImporting': 'Добавление подписок…',
  'shareImported': 'Добавлено подписок: {0}, серверов: {1}',
  'shareImportPartial': 'Добавлено подписок: {0}, серверов: {1}; ошибок: {2}',
  'shareNothingNew': 'Новых подписок или серверов нет',
  'shareImportFailed': 'QR-код не распознан или не содержит подписок OneBox',
  'editServerJson': 'Изменить JSON сервера',
  'serverJsonTitle': 'JSON: {0}',
  'serverJsonHint': 'Полный конфиг сервера. Неверный JSON не сохранится.',
  'serverJsonInvalid': 'Некорректный JSON или обязательные поля пусты',
  'serverJsonSaved': 'Сервер сохранён',
  'saveAction': 'Сохранить',
  'fileAction': 'Файл',
  'galleryQrAction': 'QR из галереи',
  'qrImageNoCode': 'В изображении не найден QR-код',
  'importConfigs': 'Импорт конфигов',
  'importConfigsHint':
      'Выгрузить выбранные конфиги в файл или импортировать файл',
  'configsDialogHint':
      'Выберите серверы и JSON-подписки для выгрузки одним массивом.',
  'configsNoServers': 'Нет серверов или JSON-подписок для выгрузки',
  'configsNothingSelected': 'Ничего не выбрано',
  'selectAll': 'Выбрать все',
  'deselectAll': 'Снять выбор',
  'importFromFileAction': 'Из файла',
  'exportConfigsAction': 'В файл',
  'configsExported': 'Выгружено конфигов: {0}',
  'configsExportFailed': 'Не удалось записать файл',
  'configsImportFailed': 'Не удалось импортировать конфиги',
  'configsFileReadFailed': 'Не удалось прочитать файл',
  'expiresLeft': '__EXPIRES__',
  'expiredShort': 'истекла',
  'noExpiry': 'Бессрочная',
  'trafficUsed': 'Трафик: {0} из {1}',
  'trafficUsedNoLimit': 'Трафик: {0} / ∞',
  'formatBytes': '__BYTES__',
  'addSubscriptionAction': 'Добавить',
  'subscriptionDialogTitle': 'Добавить подписку',
  'subscriptionUrlLabel': 'URL, ссылки серверов, JSON или base64',
  'pasteFromClipboard': 'Вставить из буфера обмена',
  'pasteAction': 'Вставить',
  'scanQrAction': 'QR-код',
  'scanQrPrompt': 'Наведите камеру на QR-код',
  'clipboardNoHttpsUrl': 'Буфер обмена пуст или не содержит ссылку/JSON',
  'importingSubscription': 'Загрузка подписки…',
  'subscriptionAdded': 'Подписка «{0}» добавлена: серверов {1}',
  'subscriptionUpdated': 'Подписка «{0}» обновлена: серверов {1}',
  'errorInsecureConnection':
      'Небезопасное соединение: разрешены только ссылки https://',
  'errorInvalidUrl': 'Некорректный формат ссылки',
  'errorNetwork': 'Ошибка сети: не удалось скачать подписку',
  'errorNoServersInSubscription': 'В подписке не найдено серверов',
  'errorBadResponse': 'Неверный формат ответа сервера',
  'serversSubscriptionTitle': 'Серверы',
  'deleteServer': 'Удалить сервер {0}',
  'pingAll': 'Пинг всех',
  'pingFailed': 'нет',
  'pingMs': '{0} мс',
  'settingsPing': 'Пинг',
  'settingsPingHint': 'Метод, тайм-аут и URL-тест',
  'pingScreenTitle': 'Пинг',
  'pingMethod': 'Метод пинга',
  'pingMethodGet': 'HTTP GET',
  'pingMethodHead': 'HTTP HEAD',
  'pingMethodTcp': 'TCP',
  'pingMethodIcmp': 'ICMP',
  'pingTimeout': 'Тайм-аут',
  'pingTimeoutHint': 'Ждать ответ не дольше',
  'pingSeconds': '{0} с',
  'pingUrlTest': 'URL-тест',
  'pingUrlTestHint': 'Адрес для GET/HEAD',
  'pingUrlPresetGoogle': 'Google · generate_204',
  'pingUrlPresetCloudflare': 'Cloudflare · generate_204',
  'pingUrlPresetGithub': 'GitHub · robots.txt',
  'pingUrlOther': 'Другой URL…',
  'pingUrlLabel': 'URL',
  'pingUrlHint': 'Для GET/HEAD',
  'defaultSubscriptionName': 'Подписка {0}',
  'close': 'Закрыть',
  'vpnActiveNotification': 'VPN активен',
  'notificationConnectingTitle': 'Подключение…',
  'notificationRunning': 'Подключено',
  'notificationServer': 'Сервер: {0}',
  'notificationPing': 'Пинг: {0}',
  'notificationPingNa': 'Пинг: —',
  'notificationModeTun': 'TUN-режим',
  'notificationModeProxy': 'Proxy-режим',
  'notificationModeTunProxy': 'TUN + Proxy',
  'notificationKillSwitch': 'Kill Switch: интернет заблокирован',
  'vpnChannelName': 'OneBox VPN',
  'settingsSearch': 'Поиск настроек',
  'settingsNoResults': 'Настройки не найдены',
  'autoSelectServer': 'Автовыбор сервера',
  'autoSelectServerHint': 'Пинговать все серверы и подключать самый быстрый',
  'onlyProvider': 'Только один провайдер',
  'onlyProviderHint': 'Учитывать серверы только выбранной подписки',
  'allProviders': 'Все провайдеры',
  'excludedProviders': 'Исключённые провайдеры',
  'excludedServers': 'Исключённые серверы',
  'excludedProvidersHint': 'Не участвуют в автовыборе',
  'excludedServersHint': 'Не участвуют в автовыборе',
  'noExcludedProviders': 'Провайдеры не исключены',
  'noExcludedServers': 'Серверы не исключены',
  'done': 'Готово',
  'sendHwid': 'Отправлять HWID',
  'sendHwidHint': 'Заголовок X-HWID в запросах подписок',
  'sendHwidForced': 'Обязательно при маскировке под Happ',
  'metadataSection': 'Метаданные подписки',
  'metadataHint': 'Какие данные из заголовков провайдера использовать',
  'metadataTitle': 'Название',
  'metadataDescription': 'Описание',
  'metadataTraffic': 'Трафик и лимит',
  'metadataExpiry': 'Срок действия',
  'metadataUpdateInterval': 'Интервал обновления',
  'metadataSupportUrl': 'Ссылка поддержки',
  'metadataWebPageUrl': 'Сайт',
  'serversSearch': 'Поиск по серверам',
  'serversNoResults': 'Серверы не найдены',
  'pingAllServers': 'Пинг всех серверов',
  'pingProviders': 'Пинг провайдеров',
  'support': 'Поддержка',
  'website': 'Сайт',
  'providerPingTooltip': 'Задержка сервера подписки',
  'reorderHint': 'Зажмите и перетащите подписку, чтобы изменить порядок',
  'licensesFull': 'Полные тексты лицензий',
  'simplifiedBottomBar': 'Упрощённый нижний бар',
  'simplifiedBottomBarHint': 'Один компактный блок без свечения',
  'routing': 'Маршрутизация',
  'routingHint': 'Что идёт через VPN, а что напрямую',
  'routingApplyHint': 'Применяется при следующем подключении',
  'directDomains': 'Домены напрямую',
  'directDomainsHint': 'В обход VPN: по одному в строке или через запятую',
  'proxyDomains': 'Домены через VPN',
  'proxyDomainsHint': 'Всегда через VPN, даже если совпадают с исключениями',
  'directIps': 'IP напрямую',
  'directIpsHint': 'IP-адреса и CIDR в обход VPN',
  'proxyIps': 'IP через VPN',
  'proxyIpsHint': 'IP-адреса и CIDR, которые всегда идут через VPN',
  'appsDirect': 'Приложения напрямую',
  'appsDirectHint': 'Выбранные приложения работают в обход VPN',
  'appsViaVpn': 'Приложения через VPN',
  'appsViaVpnHint': 'Через VPN идут только выбранные приложения',
  'appsPickerTitle': 'Выберите приложения',
  'appsPickerEmpty': 'Приложения не найдены',
  'appsLoadFailed': 'Не удалось получить список приложений',
  'appsSelected': 'Выбрано: {0}',
  'geoipSource': 'Источник GeoIP',
  'geoipSourceHint': 'Набор geoip.dat для правил geoip: в конфигурации',
  'geoipV2fly': 'v2fly (стандартный)',
  'geoipV2flyHint': 'Официальный geoip.dat от v2fly',
  'geoipLoyalsoldier': 'Loyalsoldier (расширенный)',
  'geoipLoyalsoldierHint': 'Расширенный список, включая geoip:telegram',
  'geoipCustomSources': 'Свои источники',
  'geoipAddCustom': 'Добавить свой источник',
  'geoipAddCustomHint': 'Название и прямая ссылка на geoip.dat',
  'geoipName': 'Название',
  'geoipUrl': 'URL geoip.dat',
  'geoipEmptyCustom': 'Свои источники пока не добавлены',
  'geoipDelete': 'Удалить источник',
  'geoipRefresh': 'Обновить geoip.dat',
  'geoipAdded': 'Источник GeoIP добавлен',
  'geoipSelected': 'Источник GeoIP выбран',
  'geoipInvalid': 'Укажите название и http(s)-ссылку на geoip.dat',
  'geoipDownloading': 'Скачивание geoip.dat…',
  'geoipDownloaded': 'geoip.dat обновлён',
  'geoipDownloadFailed': 'Не удалось скачать geoip.dat',
  'geositeSource': 'Источник GeoSite',
  'geositeSourceHint': 'Набор geosite.dat для правил geosite: в конфигурации',
  'geositeLoyalsoldier': 'Loyalsoldier (расширенный)',
  'geositeLoyalsoldierHint': 'Расширенный список доменов от Loyalsoldier',
  'geositeV2fly': 'v2fly (domain-list-community)',
  'geositeV2flyHint': 'Официальный список доменов v2fly',
  'geositeCustomSources': 'Свои источники GeoSite',
  'geositeAddCustom': 'Добавить свой GeoSite',
  'geositeAddCustomHint': 'Название и прямая ссылка на geosite.dat',
  'geositeUrl': 'URL geosite.dat',
  'geositeEmptyCustom': 'Свои источники GeoSite пока не добавлены',
  'geositeDelete': 'Удалить источник GeoSite',
  'geositeRefresh': 'Обновить geosite.dat',
  'geositeAdded': 'Источник GeoSite добавлен',
  'geositeSelected': 'Источник GeoSite выбран',
  'geositeInvalid': 'Укажите название и http(s)-ссылку на geosite.dat',
  'geositeDownloaded': 'geosite.dat обновлён',
  'geositeDownloadFailed': 'Не удалось скачать geosite.dat',
  'pingHttpMode': 'HTTP-режим',
  'pingHttpModeHint': 'Как отправлять запрос при пинге HTTP GET/HEAD',
  'pingHttpDefault': 'Default',
  'pingHttpDouble': 'Double',
  'pingHttpKeepAlive': 'Keep-alive',
  'faqSearch': 'Поиск по FAQ',
  'faqNoResults': 'Ничего не найдено',
  'categoryAll': 'Все',
};

const Map<String, String> _stringsEn = {
  'tabMain': 'Main',
  'tabServer': 'Servers',
  'tabSettings': 'Settings',
  'statusStoppedTitle': 'Stopped',
  'statusStoppedDescription': 'Traffic goes directly, without VPN',
  'statusStartingTitle': 'Starting…',
  'statusStartingDescription': 'Bringing up the VPN tunnel',
  'statusRunningTitle': 'VPN is on',
  'statusRunningDescription': 'Traffic is protected by the tunnel',
  'statusErrorTitle': 'Error',
  'statusErrorDescription': 'Check the config and share the logs',
  'statusStoppedShort': 'Off',
  'statusStartingShort': 'Starting',
  'statusRunningShort': 'On',
  'statusErrorShort': 'Error',
  'subscriptionServers': 'Subscription servers',
  'starting': 'Starting…',
  'connect': 'Connect',
  'disconnect': 'Disconnect',
  'retry': 'Retry',
  'shareLogs': 'Share logs',
  'logsChooser': 'OneBox logs',
  'chooseSubscription': 'Choose a subscription',
  'configMode': 'JSON config',
  'configModeHint': 'The pasted JSON config is in use. Choose a subscription to switch to servers.',
  'connectionTimeLabel': 'Connected time',
  'trafficSentLabel': 'Sent',
  'trafficReceivedLabel': 'Received',
  'settingsHint': 'Changes apply immediately',
  'appearance': 'Appearance',
  'appearanceHint': 'Theme, text size, and language',
  'connectionHint': 'Traffic mode, ads, auto-start',
  'diagnosticsHint': 'Ping and app log',
  'aboutHint': 'Version, source code, and links',
  'faq': 'FAQ',
  'faqHint': 'Answers to frequently asked questions about OneBox',
  'connectionMode': 'Connection mode',
  'connectionModeHint': 'Applied on the next connection',
  'modeTun': 'TUN',
  'modeTunHint': 'All traffic through the VPN tunnel',
  'modeProxy': 'Proxy',
  'modeProxyHint': 'Local proxy port, no tunnel',
  'modeTunPlusProxy': 'TUN + Proxy',
  'modeTunPlusProxyHint': 'Tunnel plus a local proxy port',
  'themeTitle': 'Theme',
  'themeDark': 'Dark',
  'themeLight': 'Light',
  'themeGreen': 'Green',
  'themeAmoled': 'AMOLED black',
  'sidebarHide': 'Hide sidebar',
  'sidebarShow': 'Show sidebar',
  'themeSystemShort': 'System',
  'textSize': 'Text size',
  'textSizeHint': 'Applies to the entire interface',
  'textSizeSmall': 'Small',
  'textSizeNormal': 'Normal',
  'textSizeLarge': 'Large',
  'textSizeHuge': 'Extra large',
  'animations': 'Animations',
  'animationsHint': 'Smooth transitions and interface animations',
  'language': 'Language',
  'languageAuto': 'Auto (system)',
  'languageRussian': 'Русский',
  'languageEnglish': 'English',
  'languagePersian': 'فارسی',
  'languageChinese': '中文',
  'languageHint': 'Auto follows the device language',
  'connection': 'Connection',
  'blockAds': 'Block ads',
  'blockAdsHint': 'Ad and tracking domains — on the next connection',
  'autoConnect': 'Auto-connect',
  'autoConnectHint': 'Start VPN on launch if access is already granted',
  'autoConnectOnBoot': 'Start on boot',
  'autoConnectOnBootHint': 'Bring VPN up after the device restarts',
  'killSwitch': 'Kill Switch',
  'killSwitchHint': 'Block the internet while VPN is not connected',
  'network': 'Network',
  'networkHint': 'MTU, IP type, fragmentation and MUX',
  'mtu': 'Tunnel MTU',
  'mtuHint': 'Tunnel packet size, bytes',
  'ipType': 'IP type',
  'ipTypeHint': 'Preferred address family for DNS resolution',
  'ipAuto': 'Auto',
  'ipv4': 'IPv4',
  'ipv6': 'IPv6',
  'fragmentation': 'TLS fragmentation',
  'fragmentationHint':
      'Split the TLS handshake to bypass DPI (VLESS/VMess/Trojan)',
  'fragmentPackets': 'Packets to fragment',
  'fragmentPacketsHint': 'tlshello or a range such as 1-3',
  'fragmentLength': 'Fragment length',
  'fragmentLengthHint': 'Byte range, for example 100-200',
  'fragmentInterval': 'Fragment interval',
  'fragmentIntervalHint': 'Pause between fragments in ms, for example 10-20',
  'mux': 'MUX',
  'muxHint': 'Connection multiplexing (VLESS/VMess/Trojan)',
  'muxConcurrency': 'Concurrent connections',
  'muxConcurrencyHint': 'TCP connections per mux channel',
  'muxXudp': 'Concurrent UDP',
  'muxXudpHint': 'UDP connections (XUDP)',
  'advanced': 'Advanced',
  'advancedHint': 'Idle timeout, connection limits, logs and routes',
  'advancedConnections': 'Connections',
  'idleTimeout': 'Idle timeout',
  'idleTimeoutHint':
      'Close inactive connections after N seconds (0 — no limit)',
  'maxTcpConnections': 'Max TCP connections',
  'maxTcpConnectionsHint': 'Concurrent TCP per mux channel (when MUX is on)',
  'maxUdpConnections': 'Max UDP connections',
  'maxUdpConnectionsHint': 'Concurrent UDP per mux channel (when MUX is on)',
  'logsStorage': 'Log storage',
  'logRetention': 'Retention',
  'logRetentionHint': 'How long to keep log entries',
  'retentionForever': 'Forever',
  'retention1d': '1 day',
  'retention3d': '3 days',
  'retention7d': '7 days',
  'retention14d': '14 days',
  'retention30d': '30 days',
  'excludedRoutes': 'Excluded routes',
  'excludedRoutesHint':
      'IP ranges (CIDR) outside the tunnel, one per line or comma-separated',
  'excludedRoutesPlaceholder': '192.168.0.0/16\n10.0.0.0/8',
  'advancedApplyHint': 'Applies on the next connection',
  'diagnostics': 'Diagnostics',
  'logsHint': 'Helps diagnose connection problems',
  'viewLogs': 'View logs',
  'viewLogsHint': 'In-app log console',
  'logsConsole': 'Logs',
  'logsConsoleEmpty': 'Log is empty',
  'logsSearch': 'Search the log',
  'logsFilterAll': 'All',
  'logsNoMatches': 'No matching entries',
  'logsJumpToEnd': 'Jump to end of log',
  'importLogs': 'Import logs',
  'importLogsHint': 'Share the log file',
  'clearLogs': 'Clear logs',
  'clearLogsHint': 'Delete saved entries',
  'logsCleared': 'Logs cleared',
  'logsSaved': 'Logs saved to file',
  'logsSaveFailed': 'Could not save logs',
  'about': 'About',
  'aboutDescription': 'Open-source VPN client on the xray core for Android, Android TV, Linux and Windows: VLESS, VMess, Trojan, Shadowsocks, SOCKS, and Hysteria2.',
  'githubProject': 'GitHub',
  'githubProjectHint': 'github.com/StrelaTech/onebox',
  'telegramChannel': 'Telegram',
  'telegramChannelHint': 't.me/StrelaTech',
  'licensesTitle': 'Open-source licenses',
  'licensesHint': 'Project code and libraries',
  'licensesDescription': 'OneBox is licensed under GPL-3.0.\n\nxray-core (github.com/xtls/xray-core) — MPL-2.0: the VPN core.\nquic-go (github.com/quic-go/quic-go) — MIT: HTTP/3 transport in Hysteria2.\nGo and golang.org/x/mobile — BSD-3-Clause: Go on Android.\nAndroidX, Jetpack Compose, Kotlin, Flutter (Google, JetBrains) — Apache-2.0.\nIcons — MIT.',
  'appVersion': 'App version',
  'coreVersion': 'xray core',
  'activeSubscription': 'Active subscription',
  'resetSettings': 'Reset everything',
  'resetSettingsHint': 'Delete settings, subscriptions, and config',
  'resetSettingsWarning': 'All settings, subscriptions, servers, and configuration will be deleted. This action cannot be undone.',
  'resetSettingsConfirm': 'I understand that all data will be deleted',
  'resetConfirmAction': 'Delete everything',
  'resetDone': 'Settings reset',
  'addedServers': 'Servers added: {0}',
  'noNewServers': 'No new servers found: duplicates or a parse error',
  'unrecognizedInput':
      'Could not detect the format: paste links, JSON, or base64',
  'allSubscriptions': 'All subscriptions',
  'subscriptionsServersBadge': 'sub. {0} · srv. {1}',
  'importAction': 'Import',
  'active': 'active',
  'showServers': 'Show server list',
  'hideServers': 'Hide server list',
  'noServersInSubscription': 'This subscription has no servers yet',
  'noSubscriptions': 'No subscriptions yet',
  'noSubscriptionsHint': 'Import a subscription',
  'deleteSubscription': 'Delete subscription {0}',
  'refreshSubscription': 'Refresh subscription',
  'subscriptionSettings': 'Subscriptions',
  'subscriptionSettingsHint': 'Updates, server sorting and User-Agent',
  'userAgent': 'User-Agent',
  'userAgentHint': 'Header for subscription server requests',
  'pretendHapp': 'Masquerade as Happ',
  'pretendHappHint': 'Use Happ/3.26.1 as User-Agent, 3.26.1 as X-App-Version and always send X-HWID',
  'serverSort': 'Server sorting',
  'serverSortHint': 'Order of servers inside a subscription',
  'sortSubscription': 'As in subscription',
  'sortPing': 'By ping',
  'sortName': 'By name',
  'updateInterval': 'Update interval',
  'updateIntervalHint':
      'Default interval (6h); provider interval takes priority',
  'intervalNever': 'Never',
  'interval30m': '30 minutes',
  'interval60m': '60 minutes',
  'interval2h': '2 hours',
  'interval6h': '6 hours',
  'interval12h': '12 hours',
  'interval24h': '24 hours',
  'shareSubscriptions': 'Share',
  'shareSubscriptionsHint': 'QR code with all subscriptions and configs',
  'shareDialogTitle': 'Share subscriptions',
  'shareQrHint': 'Scan the code in OneBox on another device',
  'shareQrTooLarge': 'Too much data for a single QR code',
  'shareEmpty': 'No subscriptions to share',
  'shareScanAction': 'Scan QR code',
  'shareScanPrompt': 'Point the camera at the OneBox QR code',
  'shareImporting': 'Adding subscriptions…',
  'shareImported': 'Subscriptions added: {0}, servers: {1}',
  'shareImportPartial': 'Subscriptions added: {0}, servers: {1}; errors: {2}',
  'shareNothingNew': 'No new subscriptions or servers',
  'shareImportFailed':
      'QR code was not recognized or contains no OneBox subscriptions',
  'editServerJson': 'Edit server JSON',
  'serverJsonTitle': 'JSON: {0}',
  'serverJsonHint': 'Full server config. Invalid JSON will not be saved.',
  'serverJsonInvalid': 'Invalid JSON or required fields are empty',
  'serverJsonSaved': 'Server saved',
  'saveAction': 'Save',
  'fileAction': 'File',
  'galleryQrAction': 'QR from gallery',
  'qrImageNoCode': 'No QR code found in the image',
  'importConfigs': 'Import configs',
  'importConfigsHint': 'Export selected configs to a file or import a file',
  'configsDialogHint':
      'Select servers and JSON subscriptions to export as one array.',
  'configsNoServers': 'No servers or JSON subscriptions to export',
  'configsNothingSelected': 'Nothing selected',
  'selectAll': 'Select all',
  'deselectAll': 'Deselect all',
  'importFromFileAction': 'From file',
  'exportConfigsAction': 'To file',
  'configsExported': 'Configs exported: {0}',
  'configsExportFailed': 'Could not write the file',
  'configsImportFailed': 'Could not import configs',
  'configsFileReadFailed': 'Could not read the file',
  'expiresLeft': '__EXPIRES__',
  'expiredShort': 'expired',
  'noExpiry': 'No expiry',
  'trafficUsed': 'Traffic: {0} of {1}',
  'trafficUsedNoLimit': 'Traffic: {0} / ∞',
  'formatBytes': '__BYTES__',
  'addSubscriptionAction': 'Add',
  'subscriptionDialogTitle': 'Add subscription',
  'subscriptionUrlLabel': 'URL, server links, JSON, or base64',
  'pasteFromClipboard': 'Paste from clipboard',
  'pasteAction': 'Paste',
  'scanQrAction': 'QR code',
  'scanQrPrompt': 'Point the camera at the QR code',
  'clipboardNoHttpsUrl': 'Clipboard is empty or has no link/JSON',
  'importingSubscription': 'Downloading subscription…',
  'subscriptionAdded': 'Subscription “{0}” added: {1} servers',
  'subscriptionUpdated': 'Subscription “{0}” updated: {1} servers',
  'errorInsecureConnection':
      'Insecure connection: only https:// links are allowed',
  'errorInvalidUrl': 'Invalid link format',
  'errorNetwork': 'Network error: could not download the subscription',
  'errorNoServersInSubscription': 'No servers found in the subscription',
  'errorBadResponse': 'Unexpected server response format',
  'serversSubscriptionTitle': 'Servers',
  'deleteServer': 'Delete server {0}',
  'pingAll': 'Ping all',
  'pingFailed': 'none',
  'pingMs': '{0} ms',
  'settingsPing': 'Ping',
  'settingsPingHint': 'Method, timeout, and URL test',
  'pingScreenTitle': 'Ping',
  'pingMethod': 'Ping method',
  'pingMethodGet': 'HTTP GET',
  'pingMethodHead': 'HTTP HEAD',
  'pingMethodTcp': 'TCP',
  'pingMethodIcmp': 'ICMP',
  'pingTimeout': 'Timeout',
  'pingTimeoutHint': 'Maximum wait for a reply',
  'pingSeconds': '{0} s',
  'pingUrlTest': 'URL test',
  'pingUrlTestHint': 'Address for GET/HEAD',
  'pingUrlPresetGoogle': 'Google · generate_204',
  'pingUrlPresetCloudflare': 'Cloudflare · generate_204',
  'pingUrlPresetGithub': 'GitHub · robots.txt',
  'pingUrlOther': 'Custom URL…',
  'pingUrlLabel': 'URL',
  'pingUrlHint': 'For GET/HEAD',
  'defaultSubscriptionName': 'Subscription {0}',
  'close': 'Close',
  'vpnActiveNotification': 'VPN is on',
  'notificationConnectingTitle': 'Connecting…',
  'notificationRunning': 'Connected',
  'notificationServer': 'Server: {0}',
  'notificationPing': 'Ping: {0}',
  'notificationPingNa': 'Ping: —',
  'notificationModeTun': 'TUN mode',
  'notificationModeProxy': 'Proxy mode',
  'notificationModeTunProxy': 'TUN + Proxy',
  'notificationKillSwitch': 'Kill Switch: internet blocked',
  'vpnChannelName': 'OneBox VPN',
  'settingsSearch': 'Search settings',
  'settingsNoResults': 'No settings found',
  'autoSelectServer': 'Auto-select server',
  'autoSelectServerHint': 'Ping all servers and pick the fastest',
  'onlyProvider': 'Only one provider',
  'onlyProviderHint': 'Only consider servers from the selected subscription',
  'allProviders': 'All providers',
  'excludedProviders': 'Excluded providers',
  'excludedServers': 'Excluded servers',
  'excludedProvidersHint': 'Ignored by auto-selection',
  'excludedServersHint': 'Ignored by auto-selection',
  'noExcludedProviders': 'No excluded providers',
  'noExcludedServers': 'No excluded servers',
  'done': 'Done',
  'sendHwid': 'Send HWID',
  'sendHwidHint': 'Include the X-HWID header in subscription requests',
  'sendHwidForced': 'Always enabled while masquerading as Happ',
  'metadataSection': 'Subscription metadata',
  'metadataHint': 'Which provider header values to apply',
  'metadataTitle': 'Title',
  'metadataDescription': 'Description',
  'metadataTraffic': 'Traffic and limit',
  'metadataExpiry': 'Expiration',
  'metadataUpdateInterval': 'Update interval',
  'metadataSupportUrl': 'Support link',
  'metadataWebPageUrl': 'Website',
  'serversSearch': 'Search servers',
  'serversNoResults': 'No servers found',
  'pingAllServers': 'Ping all servers',
  'pingProviders': 'Ping providers',
  'support': 'Support',
  'website': 'Website',
  'providerPingTooltip': 'Subscription host latency',
  'reorderHint': 'Press and drag a subscription to reorder',
  'licensesFull': 'Full license texts',
  'simplifiedBottomBar': 'Simplified bottom bar',
  'simplifiedBottomBarHint': 'One compact block without glow',
  'routing': 'Routing',
  'routingHint': 'What goes through the VPN and what goes direct',
  'routingApplyHint': 'Applies on the next connection',
  'directDomains': 'Direct domains',
  'directDomainsHint': 'Bypass VPN: one per line or comma-separated',
  'proxyDomains': 'Domains via VPN',
  'proxyDomainsHint': 'Always through VPN, even if also excluded',
  'directIps': 'Direct IPs',
  'directIpsHint': 'IP addresses and CIDRs that bypass the VPN',
  'proxyIps': 'IPs via VPN',
  'proxyIpsHint': 'IP addresses and CIDRs that always go through the VPN',
  'appsDirect': 'Direct apps',
  'appsDirectHint': 'Selected apps bypass the VPN',
  'appsViaVpn': 'Apps via VPN',
  'appsViaVpnHint': 'Only selected apps go through the VPN',
  'appsPickerTitle': 'Select apps',
  'appsPickerEmpty': 'No apps found',
  'appsLoadFailed': 'Could not load the app list',
  'appsSelected': 'Selected: {0}',
  'geoipSource': 'GeoIP source',
  'geoipSourceHint': 'geoip.dat dataset used for geoip: rules in the config',
  'geoipV2fly': 'v2fly (standard)',
  'geoipV2flyHint': 'Official v2fly geoip.dat',
  'geoipLoyalsoldier': 'Loyalsoldier (extended)',
  'geoipLoyalsoldierHint': 'Extended list including geoip:telegram',
  'geoipCustomSources': 'Custom sources',
  'geoipAddCustom': 'Add custom source',
  'geoipAddCustomHint': 'Name and direct link to geoip.dat',
  'geoipName': 'Name',
  'geoipUrl': 'geoip.dat URL',
  'geoipEmptyCustom': 'No custom sources yet',
  'geoipDelete': 'Delete source',
  'geoipRefresh': 'Refresh geoip.dat',
  'geoipAdded': 'GeoIP source added',
  'geoipSelected': 'GeoIP source selected',
  'geoipInvalid': 'Enter a name and an http(s) URL to geoip.dat',
  'geoipDownloading': 'Downloading geoip.dat…',
  'geoipDownloaded': 'geoip.dat updated',
  'geoipDownloadFailed': 'Could not download geoip.dat',
  'geositeSource': 'GeoSite source',
  'geositeSourceHint':
      'geosite.dat dataset used for geosite: rules in the config',
  'geositeLoyalsoldier': 'Loyalsoldier (extended)',
  'geositeLoyalsoldierHint': 'Extended domain list from Loyalsoldier',
  'geositeV2fly': 'v2fly (domain-list-community)',
  'geositeV2flyHint': 'Official v2fly domain list',
  'geositeCustomSources': 'Custom GeoSite sources',
  'geositeAddCustom': 'Add custom GeoSite',
  'geositeAddCustomHint': 'Name and direct link to geosite.dat',
  'geositeUrl': 'geosite.dat URL',
  'geositeEmptyCustom': 'No custom GeoSite sources yet',
  'geositeDelete': 'Delete GeoSite source',
  'geositeRefresh': 'Refresh geosite.dat',
  'geositeAdded': 'GeoSite source added',
  'geositeSelected': 'GeoSite source selected',
  'geositeInvalid': 'Enter a name and an http(s) URL to geosite.dat',
  'geositeDownloaded': 'geosite.dat updated',
  'geositeDownloadFailed': 'Could not download geosite.dat',
  'pingHttpMode': 'HTTP mode',
  'pingHttpModeHint': 'How to send the request for HTTP GET/HEAD ping',
  'pingHttpDefault': 'Default',
  'pingHttpDouble': 'Double',
  'pingHttpKeepAlive': 'Keep-alive',
  'faqSearch': 'Search FAQ',
  'faqNoResults': 'Nothing found',
  'categoryAll': 'All',
};

const Map<String, String> _stringsFa = {
  'tabMain': 'اصلی',
  'tabServer': 'سرورها',
  'tabSettings': 'تنظیمات',
  'statusStoppedTitle': 'متوقف',
  'statusStoppedDescription': 'ترافیک مستقیماً و بدون VPN عبور می‌کند',
  'statusStartingTitle': 'در حال اتصال…',
  'statusStartingDescription': 'در حال ایجاد تونل VPN',
  'statusRunningTitle': 'VPN روشن است',
  'statusRunningDescription': 'ترافیک با تونل محافظت می‌شود',
  'statusErrorTitle': 'خطا',
  'statusErrorDescription':
      'پیکربندی را بررسی کنید و گزارش‌ها را به اشتراک بگذارید',
  'statusStoppedShort': 'خاموش',
  'statusStartingShort': 'اتصال',
  'statusRunningShort': 'روشن',
  'statusErrorShort': 'خطا',
  'subscriptionServers': 'سرورهای اشتراک',
  'starting': 'در حال شروع…',
  'connect': 'اتصال',
  'disconnect': 'قطع اتصال',
  'retry': 'تلاش دوباره',
  'shareLogs': 'اشتراک گزارش‌ها',
  'logsChooser': 'گزارش‌های OneBox',
  'chooseSubscription': 'انتخاب اشتراک',
  'configMode': 'پیکربندی JSON',
  'configModeHint': 'پیکربندی JSON چسبانده‌شده استفاده می‌شود. برای تغییر به سرورها یک اشتراک انتخاب کنید.',
  'connectionTimeLabel': 'زمان اتصال',
  'trafficSentLabel': 'ارسال',
  'trafficReceivedLabel': 'دریافت',
  'settingsHint': 'تغییرات فوراً اعمال می‌شوند',
  'appearance': 'ظاهر',
  'appearanceHint': 'تم، اندازه متن و زبان',
  'connectionHint': 'حالت ترافیک، تبلیغات، اجرای خودکار',
  'diagnosticsHint': 'پینگ و گزارش برنامه',
  'aboutHint': 'نسخه، کد منبع و پیوندها',
  'faq': 'پرسش‌های متداول',
  'faqHint': 'پاسخ پرسش‌های رایج درباره OneBox',
  'connectionMode': 'حالت اتصال',
  'connectionModeHint': 'در اتصال بعدی اعمال می‌شود',
  'modeTun': 'TUN',
  'modeTunHint': 'همه ترافیک از تونل VPN',
  'modeProxy': 'پروکسی',
  'modeProxyHint': 'درگاه پروکسی محلی، بدون تونل',
  'modeTunPlusProxy': 'TUN + پروکسی',
  'modeTunPlusProxyHint': 'تونل به‌همراه درگاه پروکسی محلی',
  'themeTitle': 'تم',
  'themeDark': 'تیره',
  'themeLight': 'روشن',
  'themeGreen': 'سبز',
  'themeAmoled': 'AMOLED مشکی',
  'sidebarHide': 'پنهان کردن نوار کناری',
  'sidebarShow': 'نمایش نوار کناری',
  'themeSystemShort': 'سیستم',
  'textSize': 'اندازه متن',
  'textSizeHint': 'برای کل رابط اعمال می‌شود',
  'textSizeSmall': 'کوچک',
  'textSizeNormal': 'عادی',
  'textSizeLarge': 'بزرگ',
  'textSizeHuge': 'خیلی بزرگ',
  'animations': 'انیمیشن‌ها',
  'animationsHint': 'انتقال‌ها و انیمیشن‌های نرم رابط کاربری',
  'language': 'زبان',
  'languageAuto': 'خودکار (سیستم)',
  'languageRussian': 'Русский',
  'languageEnglish': 'English',
  'languagePersian': 'فارسی',
  'languageChinese': '中文',
  'languageHint': 'خودکار — بر اساس زبان سیستم دستگاه',
  'connection': 'اتصال',
  'blockAds': 'مسدودسازی تبلیغات',
  'blockAdsHint': 'دامنه‌های تبلیغاتی و ردیابی — در اتصال بعدی',
  'autoConnect': 'اتصال خودکار',
  'autoConnectHint': 'شروع VPN هنگام راه‌اندازی در صورت وجود مجوز',
  'autoConnectOnBoot': 'شروع هنگام بوت',
  'autoConnectOnBootHint': 'برقراری VPN پس از راه‌اندازی مجدد دستگاه',
  'killSwitch': 'Kill Switch',
  'killSwitchHint': 'مسدود کردن اینترنت تا زمانی که VPN متصل نیست',
  'network': 'شبکه',
  'networkHint': 'MTU، نوع IP، تکه‌سازی و MUX',
  'mtu': 'MTU تونل',
  'mtuHint': 'اندازه بسته تونل، بایت',
  'ipType': 'نوع IP',
  'ipTypeHint': 'خانواده آدرس ترجیحی برای تفکیک دامنه',
  'ipAuto': 'خودکار',
  'ipv4': 'IPv4',
  'ipv6': 'IPv6',
  'fragmentation': 'تکه‌سازی TLS',
  'fragmentationHint':
      'تقسیم دست‌دهی TLS برای دور زدن DPI (VLESS/VMess/Trojan)',
  'fragmentPackets': 'بسته‌های تکه‌شده',
  'fragmentPacketsHint': 'tlshello یا یک بازه، مثلاً 1-3',
  'fragmentLength': 'طول قطعه',
  'fragmentLengthHint': 'بازه بر حسب بایت، مثلاً 100-200',
  'fragmentInterval': 'فاصله قطعه‌ها',
  'fragmentIntervalHint': 'مکث بین قطعه‌ها بر حسب میلی‌ثانیه، مثلاً 10-20',
  'mux': 'MUX',
  'muxHint': 'چندگانه‌سازی اتصال‌ها (VLESS/VMess/Trojan)',
  'muxConcurrency': 'اتصال‌های هم‌زمان',
  'muxConcurrencyHint': 'تعداد اتصال‌های TCP در هر کانال mux',
  'muxXudp': 'UDP هم‌زمان',
  'muxXudpHint': 'تعداد اتصال‌های UDP (XUDP)',
  'advanced': 'پیشرفته',
  'advancedHint': 'زمان انتظار بی‌کاری، محدودیت اتصال‌ها، گزارش‌ها و مسیرها',
  'advancedConnections': 'اتصال‌ها',
  'idleTimeout': 'زمان انتظار بی‌کاری',
  'idleTimeoutHint':
      'بستن اتصال‌های غیرفعال پس از چند ثانیه (۰ — بدون محدودیت)',
  'maxTcpConnections': 'حداکثر اتصال‌های TCP',
  'maxTcpConnectionsHint': 'TCP هم‌زمان در هر کانال mux (با MUX روشن)',
  'maxUdpConnections': 'حداکثر اتصال‌های UDP',
  'maxUdpConnectionsHint': 'UDP هم‌زمان در هر کانال mux (با MUX روشن)',
  'logsStorage': 'ذخیره گزارش‌ها',
  'logRetention': 'مدت نگهداری',
  'logRetentionHint': 'چه مدت گزارش‌ها نگه داشته شوند',
  'retentionForever': 'همیشه',
  'retention1d': '۱ روز',
  'retention3d': '۳ روز',
  'retention7d': '۷ روز',
  'retention14d': '۱۴ روز',
  'retention30d': '۳۰ روز',
  'excludedRoutes': 'مسیرهای مستثنی',
  'excludedRoutesHint':
      'محدوده‌های IP (CIDR) خارج از تونل، هر کدام در یک خط یا با کاما',
  'excludedRoutesPlaceholder': '192.168.0.0/16\n10.0.0.0/8',
  'advancedApplyHint': 'در اتصال بعدی اعمال می‌شود',
  'diagnostics': 'عیب‌یابی',
  'logsHint': 'برای عیب‌یابی مشکلات اتصال کمک می‌کند',
  'viewLogs': 'مشاهده گزارش‌ها',
  'viewLogsHint': 'کنسول گزارش برنامه',
  'logsConsole': 'گزارش‌ها',
  'logsConsoleEmpty': 'گزارش خالی است',
  'logsSearch': 'جستجو در گزارش',
  'logsFilterAll': 'همه',
  'logsNoMatches': 'موردی یافت نشد',
  'logsJumpToEnd': 'رفتن به انتهای گزارش',
  'importLogs': 'درون‌ریزی گزارش‌ها',
  'importLogsHint': 'ارسال گزارش به‌صورت فایل',
  'clearLogs': 'پاک کردن گزارش‌ها',
  'clearLogsHint': 'حذف موارد ذخیره‌شده',
  'logsCleared': 'گزارش‌ها پاک شدند',
  'logsSaved': 'گزارش‌ها در فایل ذخیره شدند',
  'logsSaveFailed': 'ذخیره گزارش‌ها ممکن نشد',
  'about': 'درباره',
  'aboutDescription': 'کلاینت VPN متن‌باز بر پایه هسته xray برای Android، Android TV، Linux و Windows: VLESS، VMess، Trojan، Shadowsocks، SOCKS و Hysteria2.',
  'githubProject': 'GitHub',
  'githubProjectHint': 'github.com/StrelaTech/onebox',
  'telegramChannel': 'Telegram',
  'telegramChannelHint': 't.me/StrelaTech',
  'licensesTitle': 'مجوزهای متن‌باز',
  'licensesHint': 'کد و کتابخانه‌های پروژه',
  'licensesDescription': 'OneBox تحت مجوز GPL-3.0 منتشر می‌شود.\n\nxray-core (github.com/xtls/xray-core) — MPL-2.0: هسته VPN.\nquic-go (github.com/quic-go/quic-go) — MIT: انتقال HTTP/3 در Hysteria2.\nGo و golang.org/x/mobile — BSD-3-Clause: Go روی Android.\nAndroidX، Jetpack Compose، Kotlin، Flutter (Google، JetBrains) — Apache-2.0.\nآیکون‌ها — MIT.',
  'appVersion': 'نسخه برنامه',
  'coreVersion': 'هسته xray',
  'activeSubscription': 'اشتراک فعال',
  'resetSettings': 'بازنشانی همه‌چیز',
  'resetSettingsHint': 'حذف تنظیمات، اشتراک‌ها و پیکربندی',
  'resetSettingsWarning': 'همه تنظیمات، اشتراک‌ها، سرورها و پیکربندی حذف خواهند شد. این عمل قابل بازگشت نیست.',
  'resetSettingsConfirm': 'می‌دانم که همه داده‌ها حذف خواهند شد',
  'resetConfirmAction': 'حذف همه‌چیز',
  'resetDone': 'تنظیمات بازنشانی شد',
  'addedServers': 'سرورهای اضافه‌شده: {0}',
  'noNewServers': 'سرور جدیدی یافت نشد: تکراری یا خطای تجزیه',
  'unrecognizedInput': 'قالب شناسایی نشد: پیوندها، JSON یا base64 را بچسبانید',
  'allSubscriptions': 'همه اشتراک‌ها',
  'subscriptionsServersBadge': 'اشتراک {0} · سرور {1}',
  'importAction': 'درون‌ریزی',
  'active': 'فعال',
  'showServers': 'نمایش فهرست سرورها',
  'hideServers': 'پنهان کردن فهرست سرورها',
  'noServersInSubscription': 'این اشتراک هنوز سروری ندارد',
  'noSubscriptions': 'هنوز اشتراکی نیست',
  'noSubscriptionsHint': 'یک اشتراک درون‌ریزی کنید',
  'deleteSubscription': 'حذف اشتراک {0}',
  'refreshSubscription': 'به‌روزرسانی اشتراک',
  'subscriptionSettings': 'اشتراک‌ها',
  'subscriptionSettingsHint': 'به‌روزرسانی، ترتیب سرورها و User-Agent',
  'userAgent': 'User-Agent',
  'userAgentHint': 'سرآیند درخواست‌ها به سرورهای اشتراک',
  'pretendHapp': 'جعل هویت Happ',
  'pretendHappHint': 'استفاده از Happ/3.26.1 به‌عنوان User-Agent، نسخه 3.26.1 به‌عنوان X-App-Version و ارسال همیشگی X-HWID',
  'serverSort': 'ترتیب سرورها',
  'serverSortHint': 'ترتیب سرورها در فهرست اشتراک',
  'sortSubscription': 'مانند اشتراک',
  'sortPing': 'بر اساس پینگ',
  'sortName': 'بر اساس نام',
  'updateInterval': 'فاصله به‌روزرسانی',
  'updateIntervalHint': 'فاصله پیش‌فرض (۶ ساعت)؛ فاصله ارائه‌دهنده اولویت دارد',
  'intervalNever': 'هرگز',
  'interval30m': '۳۰ دقیقه',
  'interval60m': '۶۰ دقیقه',
  'interval2h': '۲ ساعت',
  'interval6h': '۶ ساعت',
  'interval12h': '۱۲ ساعت',
  'interval24h': '۲۴ ساعت',
  'shareSubscriptions': 'اشتراک‌گذاری',
  'shareSubscriptionsHint': 'کد QR با همه اشتراک‌ها و پیکربندی‌ها',
  'shareDialogTitle': 'اشتراک‌گذاری اشتراک‌ها',
  'shareQrHint': 'کد را در OneBox روی دستگاه دیگر اسکن کنید',
  'shareQrTooLarge': 'داده‌ها برای یک کد QR بیش از حد زیاد است',
  'shareEmpty': 'اشتراکی برای اشتراک‌گذاری نیست',
  'shareScanAction': 'اسکن کد QR',
  'shareScanPrompt': 'دوربین را به کد QR OneBox بگیرید',
  'shareImporting': 'در حال افزودن اشتراک‌ها…',
  'shareImported': 'اشتراک‌های افزوده‌شده: {0}، سرورها: {1}',
  'shareImportPartial': 'اشتراک‌ها: {0}، سرورها: {1}؛ خطاها: {2}',
  'shareNothingNew': 'اشتراک یا سرور جدیدی نیست',
  'shareImportFailed': 'کد QR شناسایی نشد یا اشتراک OneBox ندارد',
  'editServerJson': 'ویرایش JSON سرور',
  'serverJsonTitle': 'JSON: {0}',
  'serverJsonHint': 'پیکربندی کامل سرور. JSON نامعتبر ذخیره نمی‌شود.',
  'serverJsonInvalid': 'JSON نامعتبر است یا فیلدهای لازم خالی‌اند',
  'serverJsonSaved': 'سرور ذخیره شد',
  'saveAction': 'ذخیره',
  'fileAction': 'فایل',
  'galleryQrAction': 'QR از گالری',
  'qrImageNoCode': 'در تصویر کد QR پیدا نشد',
  'importConfigs': 'ورود پیکربندی‌ها',
  'importConfigsHint':
      'پیکربندی‌های انتخابی را در فایل ذخیره یا فایل را وارد کنید',
  'configsDialogHint':
      'سرورها و اشتراک‌های JSON را برای خروجی در یک آرایه انتخاب کنید.',
  'configsNoServers': 'سرور یا اشتراک JSON برای خروجی نیست',
  'configsNothingSelected': 'چیزی انتخاب نشده',
  'selectAll': 'انتخاب همه',
  'deselectAll': 'لغو انتخاب',
  'importFromFileAction': 'از فایل',
  'exportConfigsAction': 'به فایل',
  'configsExported': 'پیکربندی‌های ذخیره‌شده: {0}',
  'configsExportFailed': 'نوشتن فایل ممکن نشد',
  'configsImportFailed': 'ورود پیکربندی‌ها ممکن نشد',
  'configsFileReadFailed': 'خواندن فایل ممکن نشد',
  'expiresLeft': '__EXPIRES__',
  'expiredShort': 'منقضی شده',
  'noExpiry': 'بدون انقضا',
  'trafficUsed': 'ترافیک: {0} از {1}',
  'trafficUsedNoLimit': 'ترافیک: {0} / ∞',
  'formatBytes': '__BYTES__',
  'addSubscriptionAction': 'افزودن',
  'subscriptionDialogTitle': 'افزودن اشتراک',
  'subscriptionUrlLabel': 'URL، پیوند سرورها، JSON یا base64',
  'pasteFromClipboard': 'چسباندن از کلیپ‌بورد',
  'pasteAction': 'چسباندن',
  'scanQrAction': 'کد QR',
  'scanQrPrompt': 'دوربین را به کد QR بگیرید',
  'clipboardNoHttpsUrl': 'کلیپ‌بورد خالی است یا پیوند/JSON ندارد',
  'importingSubscription': 'در حال دانلود اشتراک…',
  'subscriptionAdded': 'اشتراک «{0}» اضافه شد: {1} سرور',
  'subscriptionUpdated': 'اشتراک «{0}» به‌روزرسانی شد: {1} سرور',
  'errorInsecureConnection': 'اتصال ناامن: فقط پیوندهای https:// مجاز هستند',
  'errorInvalidUrl': 'قالب پیوند نامعتبر است',
  'errorNetwork': 'خطای شبکه: دانلود اشتراک ممکن نشد',
  'errorNoServersInSubscription': 'سروری در اشتراک یافت نشد',
  'errorBadResponse': 'قالب پاسخ سرور نامعتبر است',
  'serversSubscriptionTitle': 'سرورها',
  'deleteServer': 'حذف سرور {0}',
  'pingAll': 'پینگ همه',
  'pingFailed': 'هیچ',
  'pingMs': '{0} میلی‌ثانیه',
  'settingsPing': 'پینگ',
  'settingsPingHint': 'روش، زمان انتظار و آزمون URL',
  'pingScreenTitle': 'پینگ',
  'pingMethod': 'روش پینگ',
  'pingMethodGet': 'HTTP GET',
  'pingMethodHead': 'HTTP HEAD',
  'pingMethodTcp': 'TCP',
  'pingMethodIcmp': 'ICMP',
  'pingTimeout': 'زمان انتظار',
  'pingTimeoutHint': 'حداکثر انتظار برای پاسخ',
  'pingSeconds': '{0} ثانیه',
  'pingUrlTest': 'آزمون URL',
  'pingUrlTestHint': 'آدرس برای GET/HEAD',
  'pingUrlPresetGoogle': 'Google · generate_204',
  'pingUrlPresetCloudflare': 'Cloudflare · generate_204',
  'pingUrlPresetGithub': 'GitHub · robots.txt',
  'pingUrlOther': 'URL دیگر…',
  'pingUrlLabel': 'URL',
  'pingUrlHint': 'برای GET/HEAD',
  'defaultSubscriptionName': 'اشتراک {0}',
  'close': 'بستن',
  'vpnActiveNotification': 'VPN فعال است',
  'notificationConnectingTitle': 'در حال اتصال…',
  'notificationRunning': 'متصل شد',
  'notificationServer': 'سرور: {0}',
  'notificationPing': 'پینگ: {0}',
  'notificationPingNa': 'پینگ: —',
  'notificationModeTun': 'حالت TUN',
  'notificationModeProxy': 'حالت Proxy',
  'notificationModeTunProxy': 'TUN + Proxy',
  'notificationKillSwitch': 'Kill Switch: اینترنت مسدود است',
  'vpnChannelName': 'OneBox VPN',
  'settingsSearch': 'جستجوی تنظیمات',
  'settingsNoResults': 'تنظیماتی یافت نشد',
  'autoSelectServer': 'انتخاب خودکار سرور',
  'autoSelectServerHint': 'همه سرورها را پینگ کن و سریع‌ترین را انتخاب کن',
  'onlyProvider': 'فقط یک ارائه‌دهنده',
  'onlyProviderHint': 'فقط سرورهای اشتراک انتخاب‌شده در نظر گرفته شوند',
  'allProviders': 'همه ارائه‌دهندگان',
  'excludedProviders': 'ارائه‌دهندگان مستثنی‌شده',
  'excludedServers': 'سرورهای مستثنی‌شده',
  'excludedProvidersHint': 'در انتخاب خودکار نادیده گرفته می‌شوند',
  'excludedServersHint': 'در انتخاب خودکار نادیده گرفته می‌شوند',
  'noExcludedProviders': 'هیچ ارائه‌دهنده‌ای مستثنی نشده',
  'noExcludedServers': 'هیچ سروری مستثنی نشده',
  'done': 'انجام شد',
  'sendHwid': 'ارسال HWID',
  'sendHwidHint': 'افزودن هدر X-HWID در درخواست‌های اشتراک',
  'sendHwidForced': 'هنگام جعل هویت Happ همیشه فعال است',
  'metadataSection': 'فراداده اشتراک',
  'metadataHint': 'کدام مقادیر هدر ارائه‌دهنده اعمال شوند',
  'metadataTitle': 'عنوان',
  'metadataDescription': 'توضیحات',
  'metadataTraffic': 'ترافیک و محدودیت',
  'metadataExpiry': 'تاریخ انقضا',
  'metadataUpdateInterval': 'فاصله به‌روزرسانی',
  'metadataSupportUrl': 'پیوند پشتیبانی',
  'metadataWebPageUrl': 'وب‌سایت',
  'serversSearch': 'جستجوی سرورها',
  'serversNoResults': 'سروری یافت نشد',
  'pingAllServers': 'پینگ همه سرورها',
  'pingProviders': 'پینگ ارائه‌دهندگان',
  'support': 'پشتیبانی',
  'website': 'وب‌سایت',
  'providerPingTooltip': 'تأخیر میزبان اشتراک',
  'reorderHint': 'برای تغییر ترتیب، اشتراک را نگه دارید و بکشید',
  'licensesFull': 'متن کامل مجوزها',
  'simplifiedBottomBar': 'نوار پایین ساده',
  'simplifiedBottomBarHint': 'یک بلوک فشرده بدون درخشش',
  'routing': 'مسیریابی',
  'routingHint': 'چه چیزی از VPN و چه چیزی مستقیم برود',
  'routingApplyHint': 'در اتصال بعدی اعمال می‌شود',
  'directDomains': 'دامنه‌ها مستقیم',
  'directDomainsHint': 'دور از VPN، هر کدام در یک خط یا با کاما',
  'proxyDomains': 'دامنه‌ها از VPN',
  'proxyDomainsHint': 'همیشه از VPN عبور کنند',
  'directIps': 'IP مستقیم',
  'directIpsHint': 'آدرس‌های IP و CIDR دور از VPN',
  'proxyIps': 'IP از VPN',
  'proxyIpsHint': 'آدرس‌های IP و CIDR همیشه از VPN عبور کنند',
  'appsDirect': 'برنامه‌ها مستقیم',
  'appsDirectHint': 'برنامه‌های انتخاب‌شده از VPN عبور نکنند',
  'appsViaVpn': 'برنامه‌ها از VPN',
  'appsViaVpnHint': 'فقط برنامه‌های انتخاب‌شده از VPN عبور کنند',
  'appsPickerTitle': 'برنامه‌ها را انتخاب کنید',
  'appsPickerEmpty': 'برنامه‌ای پیدا نشد',
  'appsLoadFailed': 'فهرست برنامه‌ها دریافت نشد',
  'appsSelected': 'انتخاب‌شده: {0}',
  'geoipSource': 'منبع GeoIP',
  'geoipSourceHint': 'مجموعه geoip.dat برای قوانین geoip: در پیکربندی',
  'geoipV2fly': 'v2fly (استاندارد)',
  'geoipV2flyHint': 'geoip.dat رسمی از v2fly',
  'geoipLoyalsoldier': 'Loyalsoldier (گسترده)',
  'geoipLoyalsoldierHint': 'فهرست گسترده شامل geoip:telegram',
  'geoipCustomSources': 'منابع سفارشی',
  'geoipAddCustom': 'افزودن منبع سفارشی',
  'geoipAddCustomHint': 'نام و پیوند مستقیم به geoip.dat',
  'geoipName': 'نام',
  'geoipUrl': 'نشانی geoip.dat',
  'geoipEmptyCustom': 'هنوز منبع سفارشی اضافه نشده است',
  'geoipDelete': 'حذف منبع',
  'geoipRefresh': 'به‌روزرسانی geoip.dat',
  'geoipAdded': 'منبع GeoIP اضافه شد',
  'geoipSelected': 'منبع GeoIP انتخاب شد',
  'geoipInvalid': 'نام و نشانی http(s) برای geoip.dat را وارد کنید',
  'geoipDownloading': 'در حال دانلود geoip.dat…',
  'geoipDownloaded': 'geoip.dat به‌روزرسانی شد',
  'geoipDownloadFailed': 'دانلود geoip.dat ناموفق بود',
  'geositeSource': 'منبع GeoSite',
  'geositeSourceHint': 'مجموعه geosite.dat برای قوانین geosite: در پیکربندی',
  'geositeLoyalsoldier': 'Loyalsoldier (گسترده)',
  'geositeLoyalsoldierHint': 'فهرست گسترده دامنه‌ها از Loyalsoldier',
  'geositeV2fly': 'v2fly (domain-list-community)',
  'geositeV2flyHint': 'فهرست رسمی دامنه‌های v2fly',
  'geositeCustomSources': 'منابع سفارشی GeoSite',
  'geositeAddCustom': 'افزودن GeoSite سفارشی',
  'geositeAddCustomHint': 'نام و پیوند مستقیم به geosite.dat',
  'geositeUrl': 'نشانی geosite.dat',
  'geositeEmptyCustom': 'هنوز منبع GeoSite سفارشی اضافه نشده است',
  'geositeDelete': 'حذف منبع GeoSite',
  'geositeRefresh': 'به‌روزرسانی geosite.dat',
  'geositeAdded': 'منبع GeoSite اضافه شد',
  'geositeSelected': 'منبع GeoSite انتخاب شد',
  'geositeInvalid': 'نام و نشانی http(s) برای geosite.dat را وارد کنید',
  'geositeDownloaded': 'geosite.dat به‌روزرسانی شد',
  'geositeDownloadFailed': 'دانلود geosite.dat ناموفق بود',
  'pingHttpMode': 'حالت HTTP',
  'pingHttpModeHint': 'نحوه ارسال درخواست در پینگ HTTP GET/HEAD',
  'pingHttpDefault': 'Default',
  'pingHttpDouble': 'Double',
  'pingHttpKeepAlive': 'Keep-alive',
  'faqSearch': 'جستجو در FAQ',
  'faqNoResults': 'چیزی پیدا نشد',
  'categoryAll': 'همه',
};

const Map<String, String> _stringsZh = {
  'tabMain': '主界面',
  'tabServer': '服务器',
  'tabSettings': '设置',
  'statusStoppedTitle': '已停止',
  'statusStoppedDescription': '流量直接连接，未使用 VPN',
  'statusStartingTitle': '启动中…',
  'statusStartingDescription': '正在建立 VPN 隧道',
  'statusRunningTitle': 'VPN 已开启',
  'statusRunningDescription': '流量受隧道保护',
  'statusErrorTitle': '错误',
  'statusErrorDescription': '请检查配置并分享日志',
  'statusStoppedShort': '关',
  'statusStartingShort': '启动',
  'statusRunningShort': '开',
  'statusErrorShort': '错误',
  'subscriptionServers': '订阅服务器',
  'starting': '启动中…',
  'connect': '连接',
  'disconnect': '断开',
  'retry': '重试',
  'shareLogs': '分享日志',
  'logsChooser': 'OneBox 日志',
  'chooseSubscription': '选择订阅',
  'configMode': 'JSON 配置',
  'configModeHint': '正在使用粘贴的 JSON 配置。选择订阅可切换到服务器。',
  'connectionTimeLabel': '连接时间',
  'trafficSentLabel': '已发送',
  'trafficReceivedLabel': '已接收',
  'settingsHint': '更改立即生效',
  'appearance': '外观',
  'appearanceHint': '主题、文字大小和语言',
  'connectionHint': '流量模式、广告、自动启动',
  'diagnosticsHint': 'Ping 和应用日志',
  'aboutHint': '版本、源代码和链接',
  'faq': '常见问题',
  'faqHint': '关于 OneBox 的常见问题解答',
  'connectionMode': '连接模式',
  'connectionModeHint': '下次连接时生效',
  'modeTun': 'TUN',
  'modeTunHint': '所有流量通过 VPN 隧道',
  'modeProxy': 'Proxy',
  'modeProxyHint': '本地代理端口，不使用隧道',
  'modeTunPlusProxy': 'TUN + Proxy',
  'modeTunPlusProxyHint': '隧道加本地代理端口',
  'themeTitle': '主题',
  'themeDark': '深色',
  'themeLight': '浅色',
  'themeGreen': '绿色',
  'themeAmoled': 'AMOLED 黑色',
  'sidebarHide': '隐藏侧栏',
  'sidebarShow': '显示侧栏',
  'themeSystemShort': '系统',
  'textSize': '文字大小',
  'textSizeHint': '应用于整个界面',
  'textSizeSmall': '小',
  'textSizeNormal': '正常',
  'textSizeLarge': '大',
  'textSizeHuge': '超大',
  'animations': '动画',
  'animationsHint': '平滑过渡和界面动画',
  'language': '语言',
  'languageAuto': '自动（系统）',
  'languageRussian': 'Русский',
  'languageEnglish': 'English',
  'languagePersian': 'فارسی',
  'languageChinese': '中文',
  'languageHint': '自动跟随设备语言',
  'connection': '连接',
  'blockAds': '拦截广告',
  'blockAdsHint': '广告和跟踪域名 — 下次连接时生效',
  'autoConnect': '自动连接',
  'autoConnectHint': '启动时若已授权则开启 VPN',
  'autoConnectOnBoot': '开机自启',
  'autoConnectOnBootHint': '设备重启后自动开启 VPN',
  'killSwitch': 'Kill Switch',
  'killSwitchHint': 'VPN 未连接时阻断网络',
  'network': '网络',
  'networkHint': 'MTU、IP 类型、分片与 MUX',
  'mtu': '隧道 MTU',
  'mtuHint': '隧道数据包大小，字节',
  'ipType': 'IP 类型',
  'ipTypeHint': '域名解析的首选地址族',
  'ipAuto': '自动',
  'ipv4': 'IPv4',
  'ipv6': 'IPv6',
  'fragmentation': 'TLS 分片',
  'fragmentationHint': '拆分 TLS 握手以绕过 DPI（VLESS/VMess/Trojan）',
  'fragmentPackets': '分片数据包',
  'fragmentPacketsHint': 'tlshello 或范围，例如 1-3',
  'fragmentLength': '分片长度',
  'fragmentLengthHint': '字节范围，例如 100-200',
  'fragmentInterval': '分片间隔',
  'fragmentIntervalHint': '分片间暂停，毫秒，例如 10-20',
  'mux': 'MUX',
  'muxHint': '连接多路复用（VLESS/VMess/Trojan）',
  'muxConcurrency': '并发连接',
  'muxConcurrencyHint': '每个 mux 通道的 TCP 连接数',
  'muxXudp': '并发 UDP',
  'muxXudpHint': 'UDP 连接数（XUDP）',
  'advanced': '高级',
  'advancedHint': '空闲超时、连接限制、日志和路由',
  'advancedConnections': '连接',
  'idleTimeout': '空闲超时',
  'idleTimeoutHint': 'N 秒后关闭空闲连接（0 — 不限制）',
  'maxTcpConnections': '最大 TCP 连接数',
  'maxTcpConnectionsHint': '每个 mux 通道的并发 TCP（开启 MUX 时）',
  'maxUdpConnections': '最大 UDP 连接数',
  'maxUdpConnectionsHint': '每个 mux 通道的并发 UDP（开启 MUX 时）',
  'logsStorage': '日志存储',
  'logRetention': '保留时长',
  'logRetentionHint': '日志记录保留多长时间',
  'retentionForever': '永久',
  'retention1d': '1 天',
  'retention3d': '3 天',
  'retention7d': '7 天',
  'retention14d': '14 天',
  'retention30d': '30 天',
  'excludedRoutes': '排除路由',
  'excludedRoutesHint': '不经过隧道的 IP 范围（CIDR），每行一个或用逗号分隔',
  'excludedRoutesPlaceholder': '192.168.0.0/16\n10.0.0.0/8',
  'advancedApplyHint': '下次连接时生效',
  'diagnostics': '诊断',
  'logsHint': '有助于排查连接问题',
  'viewLogs': '查看日志',
  'viewLogsHint': '应用内日志控制台',
  'logsConsole': '日志',
  'logsConsoleEmpty': '日志为空',
  'logsSearch': '搜索日志',
  'logsFilterAll': '全部',
  'logsNoMatches': '无匹配项',
  'logsJumpToEnd': '跳到日志末尾',
  'importLogs': '导出日志',
  'importLogsHint': '以文件分享日志',
  'clearLogs': '清除日志',
  'clearLogsHint': '删除已保存的记录',
  'logsCleared': '日志已清除',
  'logsSaved': '日志已保存到文件',
  'logsSaveFailed': '无法保存日志',
  'about': '关于',
  'aboutDescription': '基于 xray 核心的开源 VPN 客户端，支持 Android、Android TV、Linux 和 Windows：VLESS、VMess、Trojan、Shadowsocks、SOCKS 和 Hysteria2。',
  'githubProject': 'GitHub',
  'githubProjectHint': 'github.com/StrelaTech/onebox',
  'telegramChannel': 'Telegram',
  'telegramChannelHint': 't.me/StrelaTech',
  'licensesTitle': '开源许可证',
  'licensesHint': '项目代码和库',
  'licensesDescription': 'OneBox 采用 GPL-3.0 许可证。\n\nxray-core (github.com/xtls/xray-core) — MPL-2.0：VPN 核心。\nquic-go (github.com/quic-go/quic-go) — MIT：Hysteria2 中的 HTTP/3 传输。\nGo 和 golang.org/x/mobile — BSD-3-Clause：Android 上的 Go。\nAndroidX、Jetpack Compose、Kotlin、Flutter（Google、JetBrains）— Apache-2.0。\n图标 — MIT。',
  'appVersion': '应用版本',
  'coreVersion': 'xray 核心',
  'activeSubscription': '当前订阅',
  'resetSettings': '重置全部',
  'resetSettingsHint': '删除设置、订阅和配置',
  'resetSettingsWarning': '所有设置、订阅、服务器和配置都将被删除。此操作无法撤销。',
  'resetSettingsConfirm': '我了解所有数据将被删除',
  'resetConfirmAction': '删除全部',
  'resetDone': '设置已重置',
  'addedServers': '已添加服务器：{0}',
  'noNewServers': '未找到新服务器：重复或解析错误',
  'unrecognizedInput': '无法识别格式：请粘贴链接、JSON 或 base64',
  'allSubscriptions': '所有订阅',
  'subscriptionsServersBadge': '订阅 {0} · 服务器 {1}',
  'importAction': '导入',
  'active': '当前',
  'showServers': '显示服务器列表',
  'hideServers': '隐藏服务器列表',
  'noServersInSubscription': '此订阅还没有服务器',
  'noSubscriptions': '还没有订阅',
  'noSubscriptionsHint': '导入订阅',
  'deleteSubscription': '删除订阅 {0}',
  'refreshSubscription': '刷新订阅',
  'subscriptionSettings': '订阅',
  'subscriptionSettingsHint': '更新、服务器排序与 User-Agent',
  'userAgent': 'User-Agent',
  'userAgentHint': '向订阅服务器发送请求时的标头',
  'pretendHapp': '伪装为 Happ',
  'pretendHappHint':
      '使用 Happ/3.26.1 作为 User-Agent、3.26.1 作为 X-App-Version，并始终发送 X-HWID',
  'serverSort': '服务器排序',
  'serverSortHint': '订阅内服务器的排列顺序',
  'sortSubscription': '按订阅顺序',
  'sortPing': '按延迟',
  'sortName': '按名称',
  'updateInterval': '更新间隔',
  'updateIntervalHint': '默认间隔（6 小时）；提供商指定的间隔优先',
  'intervalNever': '从不',
  'interval30m': '30 分钟',
  'interval60m': '60 分钟',
  'interval2h': '2 小时',
  'interval6h': '6 小时',
  'interval12h': '12 小时',
  'interval24h': '24 小时',
  'shareSubscriptions': '分享',
  'shareSubscriptionsHint': '包含所有订阅和配置的二维码',
  'shareDialogTitle': '分享订阅',
  'shareQrHint': '在另一台设备的 OneBox 中扫描此二维码',
  'shareQrTooLarge': '数据过多，无法生成单个二维码',
  'shareEmpty': '没有可分享的订阅',
  'shareScanAction': '扫描二维码',
  'shareScanPrompt': '将相机对准 OneBox 二维码',
  'shareImporting': '正在添加订阅…',
  'shareImported': '已添加订阅：{0}，服务器：{1}',
  'shareImportPartial': '订阅：{0}，服务器：{1}；失败：{2}',
  'shareNothingNew': '没有新的订阅或服务器',
  'shareImportFailed': '二维码无法识别或不包含 OneBox 订阅',
  'editServerJson': '编辑服务器 JSON',
  'serverJsonTitle': 'JSON：{0}',
  'serverJsonHint': '完整服务器配置。无效 JSON 不会保存。',
  'serverJsonInvalid': 'JSON 无效或必填字段为空',
  'serverJsonSaved': '服务器已保存',
  'saveAction': '保存',
  'fileAction': '文件',
  'galleryQrAction': '从相册选二维码',
  'qrImageNoCode': '图片中未找到二维码',
  'importConfigs': '导入配置',
  'importConfigsHint': '将所选配置导出到文件，或从文件导入',
  'configsDialogHint': '选择要导出为单个数组的服务器和 JSON 订阅。',
  'configsNoServers': '没有可导出的服务器或 JSON 订阅',
  'configsNothingSelected': '未选择任何内容',
  'selectAll': '全选',
  'deselectAll': '取消全选',
  'importFromFileAction': '从文件',
  'exportConfigsAction': '到文件',
  'configsExported': '已导出配置：{0}',
  'configsExportFailed': '无法写入文件',
  'configsImportFailed': '无法导入配置',
  'configsFileReadFailed': '无法读取文件',
  'expiresLeft': '__EXPIRES__',
  'expiredShort': '已过期',
  'noExpiry': '无期限',
  'trafficUsed': '流量：{0} / {1}',
  'trafficUsedNoLimit': '流量：{0} / ∞',
  'formatBytes': '__BYTES__',
  'addSubscriptionAction': '添加',
  'subscriptionDialogTitle': '添加订阅',
  'subscriptionUrlLabel': 'URL、服务器链接、JSON 或 base64',
  'pasteFromClipboard': '从剪贴板粘贴',
  'pasteAction': '粘贴',
  'scanQrAction': '二维码',
  'scanQrPrompt': '将相机对准二维码',
  'clipboardNoHttpsUrl': '剪贴板为空或不包含链接/JSON',
  'importingSubscription': '正在下载订阅…',
  'subscriptionAdded': '订阅“{0}”已添加：{1} 个服务器',
  'subscriptionUpdated': '订阅“{0}”已更新：{1} 个服务器',
  'errorInsecureConnection': '不安全的连接：仅允许 https:// 链接',
  'errorInvalidUrl': '链接格式无效',
  'errorNetwork': '网络错误：无法下载订阅',
  'errorNoServersInSubscription': '订阅中未找到服务器',
  'errorBadResponse': '服务器响应格式错误',
  'serversSubscriptionTitle': '服务器',
  'deleteServer': '删除服务器 {0}',
  'pingAll': '全部 Ping',
  'pingFailed': '无',
  'pingMs': '{0} 毫秒',
  'settingsPing': 'Ping',
  'settingsPingHint': '方法、超时和 URL 测试',
  'pingScreenTitle': 'Ping',
  'pingMethod': 'Ping 方法',
  'pingMethodGet': 'HTTP GET',
  'pingMethodHead': 'HTTP HEAD',
  'pingMethodTcp': 'TCP',
  'pingMethodIcmp': 'ICMP',
  'pingTimeout': '超时',
  'pingTimeoutHint': '最长等待时间',
  'pingSeconds': '{0} 秒',
  'pingUrlTest': 'URL 测试',
  'pingUrlTestHint': 'GET/HEAD 使用的地址',
  'pingUrlPresetGoogle': 'Google · generate_204',
  'pingUrlPresetCloudflare': 'Cloudflare · generate_204',
  'pingUrlPresetGithub': 'GitHub · robots.txt',
  'pingUrlOther': '自定义 URL…',
  'pingUrlLabel': 'URL',
  'pingUrlHint': '用于 GET/HEAD',
  'defaultSubscriptionName': '订阅 {0}',
  'close': '关闭',
  'vpnActiveNotification': 'VPN 已启用',
  'notificationConnectingTitle': '正在连接…',
  'notificationRunning': '已连接',
  'notificationServer': '服务器：{0}',
  'notificationPing': 'Ping：{0}',
  'notificationPingNa': 'Ping：—',
  'notificationModeTun': 'TUN 模式',
  'notificationModeProxy': 'Proxy 模式',
  'notificationModeTunProxy': 'TUN + Proxy',
  'notificationKillSwitch': 'Kill Switch：网络已阻断',
  'vpnChannelName': 'OneBox VPN',
  'settingsSearch': '搜索设置',
  'settingsNoResults': '未找到设置',
  'autoSelectServer': '自动选择服务器',
  'autoSelectServerHint': 'Ping 所有服务器并选择最快的',
  'onlyProvider': '仅一个提供商',
  'onlyProviderHint': '只考虑所选订阅的服务器',
  'allProviders': '所有提供商',
  'excludedProviders': '排除的提供商',
  'excludedServers': '排除的服务器',
  'excludedProvidersHint': '自动选择时忽略',
  'excludedServersHint': '自动选择时忽略',
  'noExcludedProviders': '未排除提供商',
  'noExcludedServers': '未排除服务器',
  'done': '完成',
  'sendHwid': '发送 HWID',
  'sendHwidHint': '在订阅请求中包含 X-HWID 请求头',
  'sendHwidForced': '伪装为 Happ 时强制启用',
  'metadataSection': '订阅元数据',
  'metadataHint': '使用提供商响应头中的哪些数据',
  'metadataTitle': '标题',
  'metadataDescription': '描述',
  'metadataTraffic': '流量和限额',
  'metadataExpiry': '到期时间',
  'metadataUpdateInterval': '更新间隔',
  'metadataSupportUrl': '支持链接',
  'metadataWebPageUrl': '网站',
  'serversSearch': '搜索服务器',
  'serversNoResults': '未找到服务器',
  'pingAllServers': 'Ping 所有服务器',
  'pingProviders': 'Ping 提供商',
  'support': '支持',
  'website': '网站',
  'providerPingTooltip': '订阅主机延迟',
  'reorderHint': '长按并拖动订阅以更改顺序',
  'licensesFull': '完整许可证文本',
  'simplifiedBottomBar': '简化底部栏',
  'simplifiedBottomBarHint': '单个紧凑块，无光晕',
  'routing': '路由',
  'routingHint': '哪些流量走 VPN，哪些直连',
  'routingApplyHint': '下次连接时生效',
  'directDomains': '直连域名',
  'directDomainsHint': '绕过 VPN，每行一个或用逗号分隔',
  'proxyDomains': 'VPN 域名',
  'proxyDomainsHint': '始终走 VPN',
  'directIps': '直连 IP',
  'directIpsHint': '绕过 VPN 的 IP 和 CIDR',
  'proxyIps': 'VPN IP',
  'proxyIpsHint': '始终走 VPN 的 IP 和 CIDR',
  'appsDirect': '直连应用',
  'appsDirectHint': '所选应用绕过 VPN',
  'appsViaVpn': 'VPN 应用',
  'appsViaVpnHint': '仅所选应用走 VPN',
  'appsPickerTitle': '选择应用',
  'appsPickerEmpty': '未找到应用',
  'appsLoadFailed': '无法获取应用列表',
  'appsSelected': '已选：{0}',
  'geoipSource': 'GeoIP 来源',
  'geoipSourceHint': '用于配置中 geoip: 规则的 geoip.dat 数据集',
  'geoipV2fly': 'v2fly（标准）',
  'geoipV2flyHint': 'v2fly 官方 geoip.dat',
  'geoipLoyalsoldier': 'Loyalsoldier（扩展）',
  'geoipLoyalsoldierHint': '扩展列表，包含 geoip:telegram',
  'geoipCustomSources': '自定义来源',
  'geoipAddCustom': '添加自定义来源',
  'geoipAddCustomHint': '名称和 geoip.dat 直链',
  'geoipName': '名称',
  'geoipUrl': 'geoip.dat URL',
  'geoipEmptyCustom': '尚未添加自定义来源',
  'geoipDelete': '删除来源',
  'geoipRefresh': '刷新 geoip.dat',
  'geoipAdded': '已添加 GeoIP 来源',
  'geoipSelected': '已选择 GeoIP 来源',
  'geoipInvalid': '请输入名称和 geoip.dat 的 http(s) 链接',
  'geoipDownloading': '正在下载 geoip.dat…',
  'geoipDownloaded': 'geoip.dat 已更新',
  'geoipDownloadFailed': '无法下载 geoip.dat',
  'geositeSource': 'GeoSite 来源',
  'geositeSourceHint': '用于配置中 geosite: 规则的 geosite.dat 数据集',
  'geositeLoyalsoldier': 'Loyalsoldier（扩展）',
  'geositeLoyalsoldierHint': 'Loyalsoldier 扩展域名列表',
  'geositeV2fly': 'v2fly（domain-list-community）',
  'geositeV2flyHint': 'v2fly 官方域名列表',
  'geositeCustomSources': '自定义 GeoSite 来源',
  'geositeAddCustom': '添加自定义 GeoSite',
  'geositeAddCustomHint': '名称和 geosite.dat 直链',
  'geositeUrl': 'geosite.dat URL',
  'geositeEmptyCustom': '尚未添加自定义 GeoSite 来源',
  'geositeDelete': '删除 GeoSite 来源',
  'geositeRefresh': '刷新 geosite.dat',
  'geositeAdded': '已添加 GeoSite 来源',
  'geositeSelected': '已选择 GeoSite 来源',
  'geositeInvalid': '请输入名称和 geosite.dat 的 http(s) 链接',
  'geositeDownloaded': 'geosite.dat 已更新',
  'geositeDownloadFailed': '无法下载 geosite.dat',
  'pingHttpMode': 'HTTP 模式',
  'pingHttpModeHint': 'HTTP GET/HEAD 探测请求方式',
  'pingHttpDefault': 'Default',
  'pingHttpDouble': 'Double',
  'pingHttpKeepAlive': 'Keep-alive',
  'faqSearch': '搜索 FAQ',
  'faqNoResults': '未找到内容',
  'categoryAll': '全部',
};

const Map<String, Map<String, String>> _allStrings = {
  'ru': _stringsRu,
  'en': _stringsEn,
  'fa': _stringsFa,
  'zh': _stringsZh,
};

class OneBoxStrings {
  OneBoxStrings._(this._lang, this._s);
  final String _lang;
  final Map<String, String> _s;

  String get languageCode => _lang;

  static OneBoxStrings forLanguage(AppLanguage language, {String? systemLang}) {
    final resolved = AppLanguage.resolve(language, systemLang);
    return OneBoxStrings._(
      resolved.code,
      _allStrings[resolved.code] ?? _stringsEn,
    );
  }

  String _fmt(String template, List<Object?> args) {
    var out = template;
    for (var i = 0; i < args.length; i++) {
      out = out.replaceAll('{$i}', '${args[i]}');
    }
    return out;
  }

  String get tabMain => _s['tabMain']!;
  String get tabServer => _s['tabServer']!;
  String get tabSettings => _s['tabSettings']!;
  String get statusStoppedTitle => _s['statusStoppedTitle']!;
  String get statusStoppedDescription => _s['statusStoppedDescription']!;
  String get statusStartingTitle => _s['statusStartingTitle']!;
  String get statusStartingDescription => _s['statusStartingDescription']!;
  String get statusRunningTitle => _s['statusRunningTitle']!;
  String get statusRunningDescription => _s['statusRunningDescription']!;
  String get statusErrorTitle => _s['statusErrorTitle']!;
  String get statusErrorDescription => _s['statusErrorDescription']!;
  String get statusStoppedShort => _s['statusStoppedShort']!;
  String get statusStartingShort => _s['statusStartingShort']!;
  String get statusRunningShort => _s['statusRunningShort']!;
  String get statusErrorShort => _s['statusErrorShort']!;
  String get subscriptionServers => _s['subscriptionServers']!;
  String get starting => _s['starting']!;
  String get connect => _s['connect']!;
  String get disconnect => _s['disconnect']!;
  String get retry => _s['retry']!;
  String get shareLogs => _s['shareLogs']!;
  String get logsChooser => _s['logsChooser']!;
  String get chooseSubscription => _s['chooseSubscription']!;
  String get configMode => _s['configMode']!;
  String get configModeHint => _s['configModeHint']!;
  String get connectionTimeLabel => _s['connectionTimeLabel']!;
  String get trafficSentLabel => _s['trafficSentLabel']!;
  String get trafficReceivedLabel => _s['trafficReceivedLabel']!;
  String get settingsHint => _s['settingsHint']!;
  String get appearance => _s['appearance']!;
  String get appearanceHint => _s['appearanceHint']!;
  String get connectionHint => _s['connectionHint']!;
  String get diagnosticsHint => _s['diagnosticsHint']!;
  String get aboutHint => _s['aboutHint']!;
  String get faq => _s['faq']!;
  String get faqHint => _s['faqHint']!;
  String get connectionMode => _s['connectionMode']!;
  String get connectionModeHint => _s['connectionModeHint']!;
  String get modeTun => _s['modeTun']!;
  String get modeTunHint => _s['modeTunHint']!;
  String get modeProxy => _s['modeProxy']!;
  String get modeProxyHint => _s['modeProxyHint']!;
  String get modeTunPlusProxy => _s['modeTunPlusProxy']!;
  String get modeTunPlusProxyHint => _s['modeTunPlusProxyHint']!;
  String get themeTitle => _s['themeTitle']!;
  String get themeDark => _s['themeDark']!;
  String get themeLight => _s['themeLight']!;
  String get themeGreen => _s['themeGreen']!;
  String get themeAmoled => _s['themeAmoled']!;
  String get sidebarHide => _s['sidebarHide']!;
  String get sidebarShow => _s['sidebarShow']!;
  String get themeSystemShort => _s['themeSystemShort']!;
  String get textSize => _s['textSize']!;
  String get textSizeHint => _s['textSizeHint']!;
  String get textSizeSmall => _s['textSizeSmall']!;
  String get textSizeNormal => _s['textSizeNormal']!;
  String get textSizeLarge => _s['textSizeLarge']!;
  String get textSizeHuge => _s['textSizeHuge']!;
  String get animations => _s['animations']!;
  String get animationsHint => _s['animationsHint']!;
  String get language => _s['language']!;
  String get languageAuto => _s['languageAuto']!;
  String get languageRussian => _s['languageRussian']!;
  String get languageEnglish => _s['languageEnglish']!;
  String get languagePersian => _s['languagePersian']!;
  String get languageChinese => _s['languageChinese']!;
  String get languageHint => _s['languageHint']!;
  String get connection => _s['connection']!;
  String get blockAds => _s['blockAds']!;
  String get blockAdsHint => _s['blockAdsHint']!;
  String get autoConnect => _s['autoConnect']!;
  String get autoConnectHint => _s['autoConnectHint']!;
  String get autoConnectOnBoot => _s['autoConnectOnBoot']!;
  String get autoConnectOnBootHint => _s['autoConnectOnBootHint']!;
  String get killSwitch => _s['killSwitch']!;
  String get killSwitchHint => _s['killSwitchHint']!;
  String get network => _s['network']!;
  String get networkHint => _s['networkHint']!;
  String get mtu => _s['mtu']!;
  String get mtuHint => _s['mtuHint']!;
  String get ipType => _s['ipType']!;
  String get ipTypeHint => _s['ipTypeHint']!;
  String get ipAuto => _s['ipAuto']!;
  String get ipv4 => _s['ipv4']!;
  String get ipv6 => _s['ipv6']!;
  String get fragmentation => _s['fragmentation']!;
  String get fragmentationHint => _s['fragmentationHint']!;
  String get fragmentPackets => _s['fragmentPackets']!;
  String get fragmentPacketsHint => _s['fragmentPacketsHint']!;
  String get fragmentLength => _s['fragmentLength']!;
  String get fragmentLengthHint => _s['fragmentLengthHint']!;
  String get fragmentInterval => _s['fragmentInterval']!;
  String get fragmentIntervalHint => _s['fragmentIntervalHint']!;
  String get mux => _s['mux']!;
  String get muxHint => _s['muxHint']!;
  String get muxConcurrency => _s['muxConcurrency']!;
  String get muxConcurrencyHint => _s['muxConcurrencyHint']!;
  String get muxXudp => _s['muxXudp']!;
  String get muxXudpHint => _s['muxXudpHint']!;
  String get advanced => _s['advanced']!;
  String get advancedHint => _s['advancedHint']!;
  String get advancedConnections => _s['advancedConnections']!;
  String get idleTimeout => _s['idleTimeout']!;
  String get idleTimeoutHint => _s['idleTimeoutHint']!;
  String get maxTcpConnections => _s['maxTcpConnections']!;
  String get maxTcpConnectionsHint => _s['maxTcpConnectionsHint']!;
  String get maxUdpConnections => _s['maxUdpConnections']!;
  String get maxUdpConnectionsHint => _s['maxUdpConnectionsHint']!;
  String get logsStorage => _s['logsStorage']!;
  String get logRetention => _s['logRetention']!;
  String get logRetentionHint => _s['logRetentionHint']!;
  String get retentionForever => _s['retentionForever']!;
  String get retention1d => _s['retention1d']!;
  String get retention3d => _s['retention3d']!;
  String get retention7d => _s['retention7d']!;
  String get retention14d => _s['retention14d']!;
  String get retention30d => _s['retention30d']!;
  String get excludedRoutes => _s['excludedRoutes']!;
  String get excludedRoutesHint => _s['excludedRoutesHint']!;
  String get excludedRoutesPlaceholder => _s['excludedRoutesPlaceholder']!;
  String get advancedApplyHint => _s['advancedApplyHint']!;
  String get diagnostics => _s['diagnostics']!;
  String get logsHint => _s['logsHint']!;
  String get viewLogs => _s['viewLogs']!;
  String get viewLogsHint => _s['viewLogsHint']!;
  String get logsConsole => _s['logsConsole']!;
  String get logsConsoleEmpty => _s['logsConsoleEmpty']!;
  String get logsSearch => _s['logsSearch']!;
  String get logsFilterAll => _s['logsFilterAll']!;
  String get logsNoMatches => _s['logsNoMatches']!;
  String get logsJumpToEnd => _s['logsJumpToEnd']!;
  String get importLogs => _s['importLogs']!;
  String get importLogsHint => _s['importLogsHint']!;
  String get clearLogs => _s['clearLogs']!;
  String get clearLogsHint => _s['clearLogsHint']!;
  String get logsCleared => _s['logsCleared']!;
  String get logsSaved => _s['logsSaved']!;
  String get logsSaveFailed => _s['logsSaveFailed']!;
  String get about => _s['about']!;
  String get aboutDescription => _s['aboutDescription']!;
  String get githubProject => _s['githubProject']!;
  String get githubProjectHint => _s['githubProjectHint']!;
  String get telegramChannel => _s['telegramChannel']!;
  String get telegramChannelHint => _s['telegramChannelHint']!;
  String get licensesTitle => _s['licensesTitle']!;
  String get licensesHint => _s['licensesHint']!;
  String get licensesDescription => _s['licensesDescription']!;
  String get appVersion => _s['appVersion']!;
  String get coreVersion => _s['coreVersion']!;
  String get activeSubscription => _s['activeSubscription']!;
  String get resetSettings => _s['resetSettings']!;
  String get resetSettingsHint => _s['resetSettingsHint']!;
  String get resetSettingsWarning => _s['resetSettingsWarning']!;
  String get resetSettingsConfirm => _s['resetSettingsConfirm']!;
  String get resetConfirmAction => _s['resetConfirmAction']!;
  String get resetDone => _s['resetDone']!;
  String addedServers(int count) => _fmt(_s['addedServers']!, [count]);
  String get noNewServers => _s['noNewServers']!;
  String get unrecognizedInput => _s['unrecognizedInput']!;
  String get allSubscriptions => _s['allSubscriptions']!;
  String subscriptionsServersBadge(int subscriptions, int servers) =>
      _fmt(_s['subscriptionsServersBadge']!, [subscriptions, servers]);
  String get importAction => _s['importAction']!;
  String get active => _s['active']!;
  String get showServers => _s['showServers']!;
  String get hideServers => _s['hideServers']!;
  String get noServersInSubscription => _s['noServersInSubscription']!;
  String get noSubscriptions => _s['noSubscriptions']!;
  String get noSubscriptionsHint => _s['noSubscriptionsHint']!;
  String deleteSubscription(String name) =>
      _fmt(_s['deleteSubscription']!, [name]);
  String get refreshSubscription => _s['refreshSubscription']!;
  String get subscriptionSettings => _s['subscriptionSettings']!;
  String get subscriptionSettingsHint => _s['subscriptionSettingsHint']!;
  String get userAgent => _s['userAgent']!;
  String get userAgentHint => _s['userAgentHint']!;
  String get pretendHapp => _s['pretendHapp']!;
  String get pretendHappHint => _s['pretendHappHint']!;
  String get serverSort => _s['serverSort']!;
  String get serverSortHint => _s['serverSortHint']!;
  String get sortSubscription => _s['sortSubscription']!;
  String get sortPing => _s['sortPing']!;
  String get sortName => _s['sortName']!;
  String get updateInterval => _s['updateInterval']!;
  String get updateIntervalHint => _s['updateIntervalHint']!;
  String get intervalNever => _s['intervalNever']!;
  String get interval30m => _s['interval30m']!;
  String get interval60m => _s['interval60m']!;
  String get interval2h => _s['interval2h']!;
  String get interval6h => _s['interval6h']!;
  String get interval12h => _s['interval12h']!;
  String get interval24h => _s['interval24h']!;
  String get shareSubscriptions => _s['shareSubscriptions']!;
  String get shareSubscriptionsHint => _s['shareSubscriptionsHint']!;
  String get shareDialogTitle => _s['shareDialogTitle']!;
  String get shareQrHint => _s['shareQrHint']!;
  String get shareQrTooLarge => _s['shareQrTooLarge']!;
  String get shareEmpty => _s['shareEmpty']!;
  String get shareScanAction => _s['shareScanAction']!;
  String get shareScanPrompt => _s['shareScanPrompt']!;
  String get shareImporting => _s['shareImporting']!;
  String shareImported(int subscriptions, int servers) =>
      _fmt(_s['shareImported']!, [subscriptions, servers]);
  String shareImportPartial(int subscriptions, int servers, int failed) =>
      _fmt(_s['shareImportPartial']!, [subscriptions, servers, failed]);
  String get shareNothingNew => _s['shareNothingNew']!;
  String get shareImportFailed => _s['shareImportFailed']!;
  String get editServerJson => _s['editServerJson']!;
  String serverJsonTitle(String name) => _fmt(_s['serverJsonTitle']!, [name]);
  String get serverJsonHint => _s['serverJsonHint']!;
  String get serverJsonInvalid => _s['serverJsonInvalid']!;
  String get serverJsonSaved => _s['serverJsonSaved']!;
  String get saveAction => _s['saveAction']!;
  String get fileAction => _s['fileAction']!;
  String get galleryQrAction => _s['galleryQrAction']!;
  String get qrImageNoCode => _s['qrImageNoCode']!;
  String get importConfigs => _s['importConfigs']!;
  String get importConfigsHint => _s['importConfigsHint']!;
  String get configsDialogHint => _s['configsDialogHint']!;
  String get configsNoServers => _s['configsNoServers']!;
  String get configsNothingSelected => _s['configsNothingSelected']!;
  String get selectAll => _s['selectAll']!;
  String get deselectAll => _s['deselectAll']!;
  String get importFromFileAction => _s['importFromFileAction']!;
  String get exportConfigsAction => _s['exportConfigsAction']!;
  String configsExported(int count) => _fmt(_s['configsExported']!, [count]);
  String get configsExportFailed => _s['configsExportFailed']!;
  String get configsImportFailed => _s['configsImportFailed']!;
  String get configsFileReadFailed => _s['configsFileReadFailed']!;
  String expiresLeft(int millis) => _formatRemaining(millis);
  String get expiredShort => _s['expiredShort']!;
  String get noExpiry => _s['noExpiry']!;
  String trafficUsed(String used, String limit) =>
      _fmt(_s['trafficUsed']!, [used, limit]);
  String trafficUsedNoLimit(String value) =>
      _fmt(_s['trafficUsedNoLimit']!, [value]);
  String formatBytes(int bytes) => _formatBytes(bytes);
  String get addSubscriptionAction => _s['addSubscriptionAction']!;
  String get subscriptionDialogTitle => _s['subscriptionDialogTitle']!;
  String get subscriptionUrlLabel => _s['subscriptionUrlLabel']!;
  String get pasteFromClipboard => _s['pasteFromClipboard']!;
  String get pasteAction => _s['pasteAction']!;
  String get scanQrAction => _s['scanQrAction']!;
  String get scanQrPrompt => _s['scanQrPrompt']!;
  String get clipboardNoHttpsUrl => _s['clipboardNoHttpsUrl']!;
  String get importingSubscription => _s['importingSubscription']!;
  String subscriptionAdded(String name, int servers) =>
      _fmt(_s['subscriptionAdded']!, [name, servers]);
  String subscriptionUpdated(String name, int servers) =>
      _fmt(_s['subscriptionUpdated']!, [name, servers]);
  String get errorInsecureConnection => _s['errorInsecureConnection']!;
  String get errorInvalidUrl => _s['errorInvalidUrl']!;
  String get errorNetwork => _s['errorNetwork']!;
  String get errorNoServersInSubscription =>
      _s['errorNoServersInSubscription']!;
  String get errorBadResponse => _s['errorBadResponse']!;
  String get serversSubscriptionTitle => _s['serversSubscriptionTitle']!;
  String deleteServer(String name) => _fmt(_s['deleteServer']!, [name]);
  String get pingAll => _s['pingAll']!;
  String get pingFailed => _s['pingFailed']!;
  String pingMs(int value) => _fmt(_s['pingMs']!, [value]);
  String get settingsPing => _s['settingsPing']!;
  String get settingsPingHint => _s['settingsPingHint']!;
  String get pingScreenTitle => _s['pingScreenTitle']!;
  String get pingMethod => _s['pingMethod']!;
  String get pingMethodGet => _s['pingMethodGet']!;
  String get pingMethodHead => _s['pingMethodHead']!;
  String get pingMethodTcp => _s['pingMethodTcp']!;
  String get pingMethodIcmp => _s['pingMethodIcmp']!;
  String get pingTimeout => _s['pingTimeout']!;
  String get pingTimeoutHint => _s['pingTimeoutHint']!;
  String pingSeconds(int value) => _fmt(_s['pingSeconds']!, [value]);
  String get pingUrlTest => _s['pingUrlTest']!;
  String get pingUrlTestHint => _s['pingUrlTestHint']!;
  String get pingUrlPresetGoogle => _s['pingUrlPresetGoogle']!;
  String get pingUrlPresetCloudflare => _s['pingUrlPresetCloudflare']!;
  String get pingUrlPresetGithub => _s['pingUrlPresetGithub']!;
  String get pingUrlOther => _s['pingUrlOther']!;
  String get pingUrlLabel => _s['pingUrlLabel']!;
  String get pingUrlHint => _s['pingUrlHint']!;
  String defaultSubscriptionName(int count) =>
      _fmt(_s['defaultSubscriptionName']!, [count]);
  String get close => _s['close']!;
  String get vpnActiveNotification => _s['vpnActiveNotification']!;
  String get notificationConnectingTitle => _s['notificationConnectingTitle']!;
  String get notificationRunning => _s['notificationRunning']!;
  String notificationServer(String name) =>
      _fmt(_s['notificationServer']!, [name]);
  String notificationPing(String name) => _fmt(_s['notificationPing']!, [name]);
  String get notificationPingNa => _s['notificationPingNa']!;
  String get notificationModeTun => _s['notificationModeTun']!;
  String get notificationModeProxy => _s['notificationModeProxy']!;
  String get notificationModeTunProxy => _s['notificationModeTunProxy']!;
  String get notificationKillSwitch => _s['notificationKillSwitch']!;
  String get vpnChannelName => _s['vpnChannelName']!;

  String get settingsSearch => _s['settingsSearch']!;
  String get settingsNoResults => _s['settingsNoResults']!;
  String get autoSelectServer => _s['autoSelectServer']!;
  String get autoSelectServerHint => _s['autoSelectServerHint']!;
  String get onlyProvider => _s['onlyProvider']!;
  String get onlyProviderHint => _s['onlyProviderHint']!;
  String get allProviders => _s['allProviders']!;
  String get excludedProviders => _s['excludedProviders']!;
  String get excludedServers => _s['excludedServers']!;
  String get excludedProvidersHint => _s['excludedProvidersHint']!;
  String get excludedServersHint => _s['excludedServersHint']!;
  String get noExcludedProviders => _s['noExcludedProviders']!;
  String get noExcludedServers => _s['noExcludedServers']!;
  String get done => _s['done']!;
  String get sendHwid => _s['sendHwid']!;
  String get sendHwidHint => _s['sendHwidHint']!;
  String get sendHwidForced => _s['sendHwidForced']!;
  String get metadataSection => _s['metadataSection']!;
  String get metadataHint => _s['metadataHint']!;
  String get metadataTitle => _s['metadataTitle']!;
  String get metadataDescription => _s['metadataDescription']!;
  String get metadataTraffic => _s['metadataTraffic']!;
  String get metadataExpiry => _s['metadataExpiry']!;
  String get metadataUpdateInterval => _s['metadataUpdateInterval']!;
  String get metadataSupportUrl => _s['metadataSupportUrl']!;
  String get metadataWebPageUrl => _s['metadataWebPageUrl']!;
  String get serversSearch => _s['serversSearch']!;
  String get serversNoResults => _s['serversNoResults']!;
  String get pingAllServers => _s['pingAllServers']!;
  String get pingProviders => _s['pingProviders']!;
  String get support => _s['support']!;
  String get website => _s['website']!;
  String get providerPingTooltip => _s['providerPingTooltip']!;
  String get reorderHint => _s['reorderHint']!;
  String get licensesFull => _s['licensesFull']!;
  String get simplifiedBottomBar => _s['simplifiedBottomBar']!;
  String get simplifiedBottomBarHint => _s['simplifiedBottomBarHint']!;
  String get routing => _s['routing']!;
  String get routingHint => _s['routingHint']!;
  String get routingApplyHint => _s['routingApplyHint']!;
  String get directDomains => _s['directDomains']!;
  String get directDomainsHint => _s['directDomainsHint']!;
  String get proxyDomains => _s['proxyDomains']!;
  String get proxyDomainsHint => _s['proxyDomainsHint']!;
  String get directIps => _s['directIps']!;
  String get directIpsHint => _s['directIpsHint']!;
  String get proxyIps => _s['proxyIps']!;
  String get proxyIpsHint => _s['proxyIpsHint']!;
  String get appsDirect => _s['appsDirect']!;
  String get appsDirectHint => _s['appsDirectHint']!;
  String get appsViaVpn => _s['appsViaVpn']!;
  String get appsViaVpnHint => _s['appsViaVpnHint']!;
  String get appsPickerTitle => _s['appsPickerTitle']!;
  String get appsPickerEmpty => _s['appsPickerEmpty']!;
  String get appsLoadFailed => _s['appsLoadFailed']!;
  String get pingHttpMode => _s['pingHttpMode']!;
  String get pingHttpModeHint => _s['pingHttpModeHint']!;
  String get pingHttpDefault => _s['pingHttpDefault']!;
  String get pingHttpDouble => _s['pingHttpDouble']!;
  String get pingHttpKeepAlive => _s['pingHttpKeepAlive']!;
  String get faqSearch => _s['faqSearch']!;
  String get faqNoResults => _s['faqNoResults']!;
  String get categoryAll => _s['categoryAll']!;
  String appsSelected(int count) => _fmt(_s['appsSelected']!, [count]);
  String get geoipSource => _s['geoipSource']!;
  String get geoipSourceHint => _s['geoipSourceHint']!;
  String get geoipV2fly => _s['geoipV2fly']!;
  String get geoipV2flyHint => _s['geoipV2flyHint']!;
  String get geoipLoyalsoldier => _s['geoipLoyalsoldier']!;
  String get geoipLoyalsoldierHint => _s['geoipLoyalsoldierHint']!;
  String get geoipCustomSources => _s['geoipCustomSources']!;
  String get geoipAddCustom => _s['geoipAddCustom']!;
  String get geoipAddCustomHint => _s['geoipAddCustomHint']!;
  String get geoipName => _s['geoipName']!;
  String get geoipUrl => _s['geoipUrl']!;
  String get geoipEmptyCustom => _s['geoipEmptyCustom']!;
  String get geoipDelete => _s['geoipDelete']!;
  String get geoipRefresh => _s['geoipRefresh']!;
  String get geoipAdded => _s['geoipAdded']!;
  String get geoipSelected => _s['geoipSelected']!;
  String get geoipInvalid => _s['geoipInvalid']!;
  String get geoipDownloading => _s['geoipDownloading']!;
  String get geoipDownloaded => _s['geoipDownloaded']!;
  String get geoipDownloadFailed => _s['geoipDownloadFailed']!;
  String get geositeSource => _s['geositeSource']!;
  String get geositeSourceHint => _s['geositeSourceHint']!;
  String get geositeLoyalsoldier => _s['geositeLoyalsoldier']!;
  String get geositeLoyalsoldierHint => _s['geositeLoyalsoldierHint']!;
  String get geositeV2fly => _s['geositeV2fly']!;
  String get geositeV2flyHint => _s['geositeV2flyHint']!;
  String get geositeCustomSources => _s['geositeCustomSources']!;
  String get geositeAddCustom => _s['geositeAddCustom']!;
  String get geositeAddCustomHint => _s['geositeAddCustomHint']!;
  String get geositeUrl => _s['geositeUrl']!;
  String get geositeEmptyCustom => _s['geositeEmptyCustom']!;
  String get geositeDelete => _s['geositeDelete']!;
  String get geositeRefresh => _s['geositeRefresh']!;
  String get geositeAdded => _s['geositeAdded']!;
  String get geositeSelected => _s['geositeSelected']!;
  String get geositeInvalid => _s['geositeInvalid']!;
  String get geositeDownloaded => _s['geositeDownloaded']!;
  String get geositeDownloadFailed => _s['geositeDownloadFailed']!;

  static const _millisPerHour = 3600000;

  String _formatRemaining(int millis) {
    final diff = millis - DateTime.now().millisecondsSinceEpoch;
    if (diff <= 0) return expiredShort;
    final hours = (diff + _millisPerHour - 1) ~/ _millisPerHour;
    final int count;
    final String unit;
    if (hours < 48) {
      count = hours;
      unit = _remainingUnits[0];
    } else if (hours < 48 * 60) {
      count = (hours + 23) ~/ 24;
      unit = _remainingUnits[1];
    } else {
      final months = (hours / 24.0 / 30.436875).round();
      count = math.max(2, months);
      unit = _remainingUnits[2];
    }
    switch (_lang) {
      case 'ru':
        return 'Осталось $count $unit';
      case 'fa':
        return 'باقی‌مانده $count $unit';
      case 'zh':
        return '剩余 $count $unit';
      default:
        return '$count $unit left';
    }
  }

  List<String> get _remainingUnits {
    switch (_lang) {
      case 'ru':
        return const ['ч.', 'дн.', 'мес.'];
      case 'fa':
        return const ['ساعت', 'روز', 'ماه'];
      case 'zh':
        return const ['小时', '天', '个月'];
      default:
        return const ['h', 'd', 'mo'];
    }
  }

  List<String> get _byteUnits {
    switch (_lang) {
      case 'ru':
        return const ['Б', 'КБ', 'МБ', 'ГБ', 'ТБ'];
      case 'fa':
        return const ['بایت', 'کیلوبایت', 'مگابایت', 'گیگابایت', 'ترابایت'];
      case 'zh':
        return const ['字节', 'KB', 'MB', 'GB', 'TB'];
      default:
        return const ['B', 'KB', 'MB', 'GB', 'TB'];
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 0) return '—';
    var value = bytes.toDouble();
    var index = 0;
    final units = _byteUnits;
    while (value >= 1024.0 && index < units.length - 1) {
      value /= 1024.0;
      index++;
    }
    if (index == 0) return '$bytes ${units[0]}';
    final text = value % 1.0 == 0.0
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
    return '$text ${units[index]}';
  }
}
