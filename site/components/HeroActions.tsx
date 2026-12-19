"use client";

import { useRouter } from "next/navigation";
import { Button } from "@/components/Button";

const RELEASES = "https://github.com/StrelaTech/onebox/releases";

export function HeroActions() {
  const router = useRouter();

  return (
    <div className="heroActions">
      <Button onClick={() => window.open(RELEASES, "_blank", "noopener")}>
        Скачать OneBox
      </Button>
      <Button variant="secondary" onClick={() => router.push("/faq")}>
        Открыть FAQ
      </Button>
    </div>
  );
}
