import type { Metadata } from "next";
import "./globals.css";
import "../src/styles/tokens.css";

export const metadata: Metadata = {
  title: "OneBox — VPN-клиент на xray-core для Android, Linux и Windows",
  description:
    "OneBox — открытый VPN-клиент на xray-core: VLESS, VMess, Trojan, Shadowsocks, SOCKS, Hysteria2, подписки, QR-импорт, TUN/Proxy, Kill Switch. Android, Linux, Windows.",
};

const themeScript = `(function(){try{var t=localStorage.getItem('onebox-theme');document.documentElement.dataset.theme=(t==='light'||t==='dark')?t:'dark';}catch(e){document.documentElement.dataset.theme='dark';}})();`;

export default function RootLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="ru" data-theme="dark" suppressHydrationWarning>
      <head>
        <script dangerouslySetInnerHTML={{ __html: themeScript }} />
      </head>
      <body>{children}</body>
    </html>
  );
}
