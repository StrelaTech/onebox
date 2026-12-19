import Link from "next/link";
import { Checkbox } from "@/components/Checkbox";
import { HeroActions } from "@/components/HeroActions";
import { ThemeToggle } from "@/components/ThemeToggle";
import { faqCategories } from "@/data/faq";

const RELEASES = "https://github.com/StrelaTech/onebox/releases";
const GITHUB = "https://github.com/StrelaTech/onebox";
const TELEGRAM = "https://t.me/StrelaTech";

function LogoMark() {
  return (
    <span className="brandMark" aria-hidden="true">
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round">
        <path d="M12 3 4 6.5v5.2c0 4.6 3.3 7.9 8 9.3 4.7-1.4 8-4.7 8-9.3V6.5L12 3z" />
        <path d="m9 12 2.1 2.1L15.2 10" />
      </svg>
    </span>
  );
}

function Icon({ name }: { name: string }) {
  const common = {
    width: 21,
    height: 21,
    viewBox: "0 0 24 24",
    fill: "none",
    stroke: "currentColor",
    strokeWidth: 2,
    strokeLinecap: "round" as const,
    strokeLinejoin: "round" as const,
    "aria-hidden": true,
  };
  switch (name) {
    case "shield":
      return (
        <svg {...common}>
          <path d="M12 3 4 6.5v5.2c0 4.6 3.3 7.9 8 9.3 4.7-1.4 8-4.7 8-9.3V6.5L12 3z" />
        </svg>
      );
    case "zap":
      return (
        <svg {...common}>
          <path d="M13 2 4.5 13.5H11L10 22l8.5-11.5H12L13 2z" />
        </svg>
      );
    case "globe":
      return (
        <svg {...common}>
          <circle cx="12" cy="12" r="9" />
          <path d="M3 12h18M12 3a15 15 0 0 1 0 18M12 3a15 15 0 0 0 0 18" />
        </svg>
      );
    case "qr":
      return (
        <svg {...common}>
          <rect x="3" y="3" width="7" height="7" rx="1" />
          <rect x="14" y="3" width="7" height="7" rx="1" />
          <rect x="3" y="14" width="7" height="7" rx="1" />
          <path d="M14 14h3v3h-3zM20 14v3M14 20h6" />
        </svg>
      );
    case "linux":
      return (
        <svg {...common}>
          <path d="M12 2c-2 0-3.2 1.6-3.2 4.2 0 1.4-.6 2.3-1.5 3.5C6 11.3 5 13 5 15.5 5 19 8 22 12 22s7-3 7-6.5c0-2.5-1-4.2-2.3-5.8-.9-1.2-1.5-2.1-1.5-3.5C15.2 3.6 14 2 12 2z" />
        </svg>
      );
    case "android":
      return (
        <svg {...common}>
          <path d="M5 10h14v8a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2v-8zM7 10a5 5 0 0 1 10 0M8 6l-1-2M16 6l1-2" />
          <circle cx="9.5" cy="14" r=".7" fill="currentColor" />
          <circle cx="14.5" cy="14" r=".7" fill="currentColor" />
        </svg>
      );
    case "windows":
      return (
        <svg {...common}>
          <path d="M3 5.5 10.5 4v7.2H3V5.5zM12 3.8 21 2.5v8.7h-9V3.8zM3 12.8h7.5V20L3 18.5v-5.7zM12 12.8h9v8.7l-9-1.3v-7.4z" />
        </svg>
      );
    default:
      return (
        <svg {...common}>
          <circle cx="12" cy="12" r="9" />
        </svg>
      );
  }
}

const features = [
  {
    icon: "zap",
    title: "Ядро xray-core",
    text: "VLESS, VMess, Trojan, Shadowsocks, SOCKS и Hysteria2. Reality, TLS, WebSocket, gRPC, MUX и фрагментация TLS.",
  },
  {
    icon: "globe",
    title: "Подписки и серверы",
    text: "Импорт по https-ссылке, QR-коду, из файла, JSON или base64. Автообновление подписок, сортировка по пингу и ручной JSON-редактор.",
  },
  {
    icon: "shield",
    title: "TUN, Proxy и Kill Switch",
    text: "Весь трафик через туннель или локальный SOCKS5 127.0.0.1:10808. Kill Switch не даст трафику уйти напрямую при обрыве.",
  },
  {
    icon: "qr",
    title: "Быстрый импорт и шаринг",
    text: "Сканирование QR камерой или из галереи, экспорт конфигов в файл, отправка QR и текста на другое устройство.",
  },
  {
    icon: "linux",
    title: "Linux без лишних прав",
    text: "Пакеты .deb, .rpm, Arch, .run и AppImage. CAP_NET_ADMIN только у бинаря и узкие sudo-обёртки для ip, nft и resolvectl.",
  },
  {
    icon: "android",
    title: "Открытый код и приватность",
    text: "Без аккаунта, рекламы и телеметрии. Настройки и логи хранятся локально, а исходники открыты на GitHub.",
  },
];

const popularIds = ["add-server", "mode", "no-internet", "linux-auto"];
const allItems = faqCategories.flatMap((category) =>
  category.items.map((item) => ({ ...item, category: category.title })),
);
const popularFaq = popularIds
  .map((id) => allItems.find((item) => item.id === id))
  .filter((item): item is NonNullable<typeof item> => Boolean(item));

export default function HomePage() {
  return (
    <>
      <header className="siteHeader">
        <div className="container headerInner">
          <Link href="/" className="brand">
            <LogoMark />
            OneBox
          </Link>
          <nav className="nav" aria-label="Основная навигация">
            <a href="#features">Возможности</a>
            <a href="#platforms">Скачать</a>
            <a href="#start">Как подключить</a>
            <Link href="/faq">FAQ</Link>
            <a href={GITHUB} target="_blank" rel="noreferrer">
              GitHub
            </a>
          </nav>
          <div className="headerActions">
            <ThemeToggle />
          </div>
        </div>
      </header>

      <main>
        <section className="hero">
          <div className="container heroGrid">
            <div>
              <p className="eyebrow">VPN-клиент на xray-core</p>
              <h1 className="heroTitle">
                Один туннель.
                <br />
                Все ваши устройства.
              </h1>
              <p className="heroText">
                OneBox — открытый VPN-клиент для Android, Linux и Windows.
                Подписки, серверы и подключение в одном приложении: от
                сканирования QR до TUN-туннеля с Kill Switch.
              </p>
              <HeroActions />
              <div className="badges">
                <span className="badge badgeAccent">Версия 26.1.2</span>
                <span className="badge">Android 7.0+</span>
                <span className="badge">Linux x86_64</span>
                <span className="badge">Windows x64</span>
                <span className="badge">GPL-3.0</span>
              </div>
            </div>

            <div className="mockWrap" aria-hidden="true">
              <div className="mockGlow" />
              <div className="mockApp">
                <div className="mockTop">
                  <span className="mockBrand">
                    <LogoMark />
                    OneBox
                  </span>
                  <span className="mockStatus">
                    <span className="mockStatusDot" />
                    VPN включён
                  </span>
                </div>

                <div className="mockConnect">
                  <span className="mockConnectLabel">Защищено</span>
                  <span className="mockConnectState">Подключено</span>
                  <span className="mockConnectLabel">00:42:18</span>
                </div>

                <div className="mockServer">
                  <div className="mockServerLabel">Активный сервер</div>
                  <div className="mockServerName">🇳🇱 Amsterdam · VLESS Reality</div>
                </div>

                <div className="mockChecks">
                  <Checkbox defaultChecked label="Kill Switch" />
                  <Checkbox defaultChecked label="Блокировать рекламу" />
                  <Checkbox label="Автоподключение" />
                </div>

                <div className="mockBubbles">
                  <span className="mockBubble">
                    <Icon name="shield" />
                  </span>
                  <span className="mockBubble mockBubbleActive">
                    <Icon name="globe" />
                    Серверы
                  </span>
                  <span className="mockBubble">
                    <Icon name="zap" />
                  </span>
                </div>
              </div>
            </div>
          </div>
        </section>

        <section className="section sectionAlt" id="features">
          <div className="container">
            <div className="sectionHead">
              <h2 className="sectionTitle">Всё для стабильного VPN</h2>
              <p className="sectionText">
                Современные протоколы, удобный импорт конфигураций и аккуратный
                интерфейс на всех платформах.
              </p>
            </div>
            <div className="grid3">
              {features.map((feature) => (
                <article className="card" key={feature.title}>
                  <span className="cardIcon">
                    <Icon name={feature.icon} />
                  </span>
                  <h3 className="cardTitle">{feature.title}</h3>
                  <p className="cardText">{feature.text}</p>
                </article>
              ))}
            </div>
          </div>
        </section>

        <section className="section" id="platforms">
          <div className="container">
            <div className="sectionHead">
              <h2 className="sectionTitle">Скачать для вашей платформы</h2>
              <p className="sectionText">
                Все сборки публикуются на странице GitHub Releases. Настройки и
                подписки сохраняются при обновлении.
              </p>
            </div>
            <div className="grid3">
              <article className="card platformCard">
                <span className="cardIcon">
                  <Icon name="android" />
                </span>
                <h3 className="cardTitle">Android</h3>
                <p className="cardText">
                  APK для Android 7.0 и новее. VpnService, автозапуск при
                  загрузке и работа в фоне.
                </p>
                <div className="platformLinks">
                  <a
                    className="platformLink"
                    href={RELEASES}
                    target="_blank"
                    rel="noreferrer"
                  >
                    APK · Releases
                  </a>
                </div>
              </article>

              <article className="card platformCard">
                <span className="cardIcon">
                  <Icon name="linux" />
                </span>
                <h3 className="cardTitle">Linux</h3>
                <p className="cardText">
                  Arch, Debian/Ubuntu, Fedora/RHEL/openSUSE, универсальный .run
                  и AppImage. Пакеты сами настраивают права TUN.
                </p>
                <div className="platformLinks">
                  <a
                    className="platformLink"
                    href={RELEASES}
                    target="_blank"
                    rel="noreferrer"
                  >
                    .deb / .rpm / Arch
                  </a>
                  <a
                    className="platformLink platformLinkSecondary"
                    href={RELEASES}
                    target="_blank"
                    rel="noreferrer"
                  >
                    .run / AppImage
                  </a>
                </div>
              </article>

              <article className="card platformCard">
                <span className="cardIcon">
                  <Icon name="windows" />
                </span>
                <h3 className="cardTitle">Windows</h3>
                <p className="cardText">
                  Установщик setup.exe и портативный zip-архив для Windows x64.
                </p>
                <div className="platformLinks">
                  <a
                    className="platformLink"
                    href={RELEASES}
                    target="_blank"
                    rel="noreferrer"
                  >
                    setup.exe / zip
                  </a>
                </div>
              </article>
            </div>
          </div>
        </section>

        <section className="section sectionAlt" id="start">
          <div className="container">
            <div className="sectionHead">
              <h2 className="sectionTitle">Подключение за три шага</h2>
              <p className="sectionText">
                OneBox не продаёт VPN-доступ — используйте свою подписку,
                сервер или JSON-конфиг.
              </p>
            </div>
            <div className="grid3">
              <article className="card">
                <span className="stepNumber">1</span>
                <h3 className="cardTitle">Установите приложение</h3>
                <p className="cardText">
                  Скачайте APK, пакет для Linux или установщик Windows со
                  страницы Releases. На Linux пакет сразу настроит TUN.
                </p>
              </article>
              <article className="card">
                <span className="stepNumber">2</span>
                <h3 className="cardTitle">Добавьте подписку или сервер</h3>
                <p className="cardText">
                  Вставьте ссылку https://, отсканируйте QR, импортируйте файл
                  или JSON. Дубликаты серверов отфильтруются автоматически.
                </p>
              </article>
              <article className="card">
                <span className="stepNumber">3</span>
                <h3 className="cardTitle">Выберите сервер и подключитесь</h3>
                <p className="cardText">
                  Проверьте пинг, выберите режим TUN или Proxy и нажмите
                  «Подключиться». При необходимости включите Kill Switch.
                </p>
              </article>
            </div>
          </div>
        </section>

        <section className="section" id="faq">
          <div className="container">
            <div className="sectionHead">
              <h2 className="sectionTitle">Частые вопросы</h2>
              <p className="sectionText">
                Подключение, подписки, скорость, права TUN на Linux и
                диагностика. Полный список — на отдельной странице FAQ.
              </p>
            </div>
            <div className="faqPreview">
              {popularFaq.map((item) => (
                <details key={item.id}>
                  <summary>{item.question}</summary>
                  <p>{item.answer}</p>
                </details>
              ))}
            </div>
            <div className="heroActions">
              <Link
                href="/faq"
                className="platformLink"
                style={{ padding: "12px 20px", fontSize: 14 }}
              >
                Открыть весь FAQ
              </Link>
            </div>
          </div>
        </section>
      </main>

      <footer className="siteFooter">
        <div className="container footerInner">
          <span>© 2026 OneBox · GPL-3.0 · StrelaTech</span>
          <div className="footerLinks">
            <a href={GITHUB} target="_blank" rel="noreferrer">
              GitHub
            </a>
            <a href={TELEGRAM} target="_blank" rel="noreferrer">
              Telegram
            </a>
            <a href={RELEASES} target="_blank" rel="noreferrer">
              Releases
            </a>
            <Link href="/faq">FAQ</Link>
          </div>
        </div>
      </footer>
    </>
  );
}
