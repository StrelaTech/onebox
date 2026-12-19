import Link from "next/link";
import { FaqBrowser } from "@/components/FaqBrowser";
import { ThemeToggle } from "@/components/ThemeToggle";
import { totalFaqCount } from "@/data/faq";

const GITHUB = "https://github.com/StrelaTech/onebox";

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

export default function FaqPage() {
  return (
    <>
      <header className="siteHeader">
        <div className="container headerInner">
          <Link href="/" className="brand">
            <LogoMark />
            OneBox
          </Link>
          <nav className="nav" aria-label="Основная навигация">
            <Link href="/#features">Возможности</Link>
            <Link href="/#platforms">Скачать</Link>
            <Link href="/#start">Как подключить</Link>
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
        <section className="faqHero">
          <div className="container">
            <p className="eyebrow">База знаний OneBox</p>
            <h1 className="faqHeroTitle">FAQ</h1>
            <p className="faqHeroText">
              {totalFaqCount} ответов о подключении, подписках, серверах,
              скорости, правах TUN на Linux, данных и диагностике. Ищите по
              словам — например, «не работает», «подписка» или «ping».
            </p>
          </div>
        </section>

        <section className="faqPageBody">
          <div className="container">
            <FaqBrowser />
          </div>
        </section>
      </main>

      <footer className="siteFooter">
        <div className="container footerInner">
          <span>© 2026 OneBox · GPL-3.0 · StrelaTech</span>
          <div className="footerLinks">
            <Link href="/">На главную</Link>
            <a href={GITHUB} target="_blank" rel="noreferrer">
              GitHub
            </a>
            <a href={`${GITHUB}/issues`} target="_blank" rel="noreferrer">
              Сообщить об ошибке
            </a>
          </div>
        </div>
      </footer>
    </>
  );
}
