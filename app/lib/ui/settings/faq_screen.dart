import 'package:flutter/material.dart';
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
  ],
};

class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key, required this.app, required this.onClose});
  final AppState app;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final s = app.s;
    final colors = context.suiColors;
    final entries = _faq[s.languageCode] ?? _faq['en']!;
    return SettingsScaffold(
      title: s.faq,
      onClose: onClose,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.faqHint,
              style: context.suiTheme.textStyles.footnote2
                  .copyWith(color: colors.onSurfaceContainerVariant),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < entries.length; i++) ...[
              _FaqTile(entry: entries[i]),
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
  const _FaqTile({required this.entry});
  final _FaqEntry entry;

  @override
  State<_FaqTile> createState() => _FaqTileState();
}

class _FaqTileState extends State<_FaqTile> {
  bool _open = false;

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
                      style: styles.headline2
                          .copyWith(color: colors.onSurfaceContainer),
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
            crossFadeState:
                _open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: Motion.of(const Duration(milliseconds: 180)),
            sizeCurve: Curves.easeOutCubic,
          ),
        ],
      ),
    );
  }
}
