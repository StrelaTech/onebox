"use client";

import { useMemo, useState } from "react";
import { Button } from "@/components/Button";
import { Input } from "@/components/Input";
import { faqCategories, totalFaqCount } from "@/data/faq";

function SearchIcon() {
  return (
    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" aria-hidden="true">
      <circle cx="11" cy="11" r="7" />
      <path d="M16.5 16.5 21 21" />
    </svg>
  );
}

export function FaqBrowser() {
  const [query, setQuery] = useState("");
  const [category, setCategory] = useState("all");
  const [openIds, setOpenIds] = useState<Set<string>>(new Set());

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    return faqCategories
      .filter((c) => category === "all" || c.id === category)
      .map((c) => ({
        ...c,
        items: c.items.filter((item) => {
          if (!q) return true;
          return (
            item.question.toLowerCase().includes(q) ||
            item.answer.toLowerCase().includes(q)
          );
        }),
      }))
      .filter((c) => c.items.length > 0);
  }, [query, category]);

  const resultCount = filtered.reduce((sum, c) => sum + c.items.length, 0);

  function toggle(id: string) {
    setOpenIds((prev) => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id);
      else next.add(id);
      return next;
    });
  }

  return (
    <div className="faqBrowser">
      <div className="faqSearchRow">
        <Input
          placeholder="Поиск по вопросам: «не работает», «подписка», «TUN», «ping»…"
          aria-label="Поиск по FAQ"
          value={query}
          onChange={(e) => setQuery(e.target.value)}
          leadingIcon={<SearchIcon />}
        />
        {(query || category !== "all") && (
          <Button
            variant="secondary"
            onClick={() => {
              setQuery("");
              setCategory("all");
            }}
          >
            Сбросить
          </Button>
        )}
      </div>

      <div className="faqChips" role="tablist" aria-label="Категории FAQ">
        <button
          type="button"
          role="tab"
          aria-selected={category === "all"}
          className={`faqChip ${category === "all" ? "faqChipActive" : ""}`}
          onClick={() => setCategory("all")}
        >
          Все <span>{totalFaqCount}</span>
        </button>
        {faqCategories.map((c) => (
          <button
            key={c.id}
            type="button"
            role="tab"
            aria-selected={category === c.id}
            className={`faqChip ${category === c.id ? "faqChipActive" : ""}`}
            onClick={() => setCategory(c.id)}
          >
            {c.title} <span>{c.items.length}</span>
          </button>
        ))}
      </div>

      <p className="faqCount">
        Найдено вопросов: <strong>{resultCount}</strong>
      </p>

      {resultCount === 0 ? (
        <div className="faqEmpty">
          <h2>Ничего не найдено</h2>
          <p>
            Попробуйте изменить запрос или выбрать другую категорию. Если
            ответа нет — создайте issue в{" "}
            <a
              href="https://github.com/StrelaTech/onebox/issues"
              target="_blank"
              rel="noreferrer"
            >
              GitHub
            </a>
            .
          </p>
        </div>
      ) : (
        <div className="faqGroups">
          {filtered.map((group) => (
            <section key={group.id} className="faqGroup">
              <h2>{group.title}</h2>
              <div className="faqList">
                {group.items.map((item) => {
                  const open = openIds.has(item.id);
                  return (
                    <article
                      key={item.id}
                      className={`faqItem ${open ? "faqItemOpen" : ""}`}
                    >
                      <button
                        type="button"
                        className="faqQuestion"
                        aria-expanded={open}
                        aria-controls={`answer-${item.id}`}
                        onClick={() => toggle(item.id)}
                      >
                        <span>{item.question}</span>
                        <svg
                          className="faqChevron"
                          width="18"
                          height="18"
                          viewBox="0 0 24 24"
                          fill="none"
                          stroke="currentColor"
                          strokeWidth="2.2"
                          strokeLinecap="round"
                          strokeLinejoin="round"
                          aria-hidden="true"
                        >
                          <path d="m6 9 6 6 6-6" />
                        </svg>
                      </button>
                      <div
                        id={`answer-${item.id}`}
                        className="faqAnswer"
                        hidden={!open}
                      >
                        {item.answer}
                      </div>
                    </article>
                  );
                })}
              </div>
            </section>
          ))}
        </div>
      )}
    </div>
  );
}
