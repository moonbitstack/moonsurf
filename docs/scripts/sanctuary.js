(() => {
  const THEME_KEY = "moonsurf_theme_mode";
  const TZ_KEY = "moonsurf_tz";
  const LANG_KEY = "moonsurf_lang";

  const root = document.documentElement;
  const markScroll = () => root.classList.toggle("at-top", window.scrollY === 0);
  window.addEventListener("scroll", markScroll, { passive: true });
  markScroll();

  function detectLang() {
    const saved = sessionStorage.getItem(LANG_KEY);
    if (saved === "zh" || saved === "en") return saved;
    const primary = String(
      (navigator.languages && navigator.languages[0]) || navigator.language || "",
    ).toLowerCase();
    if (primary.startsWith("zh")) return "zh";
    if (primary.startsWith("en")) return "en";
    return "en";
  }

  function defaultTz() {
    try {
      return Intl.DateTimeFormat().resolvedOptions().timeZone || "UTC";
    } catch (_) {
      return "UTC";
    }
  }

  function hourInTz(tz) {
    try {
      const parts = new Intl.DateTimeFormat("en-GB", {
        hour: "numeric",
        hour12: false,
        timeZone: tz,
      }).formatToParts(new Date());
      const h = parts.find((p) => p.type === "hour");
      return h ? Number(h.value) % 24 : new Date().getHours();
    } catch (_) {
      return new Date().getHours();
    }
  }

  function resolveTheme(mode, tz) {
    if (mode === "light" || mode === "dark") return mode;
    if (mode === "scheduled") {
      const h = hourInTz(tz);
      return h >= 7 && h < 19 ? "light" : "dark";
    }
    return window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches
      ? "dark"
      : "light";
  }

  function applyTheme(mode, persist = true) {
    const tz = sessionStorage.getItem(TZ_KEY) || defaultTz();
    if (persist) sessionStorage.setItem(THEME_KEY, mode);
    const resolved = resolveTheme(mode, tz);
    root.dataset.themeMode = mode;
    root.dataset.resolvedTheme = resolved;
    document.querySelectorAll("[data-theme-opt]").forEach((btn) => {
      btn.setAttribute("aria-pressed", btn.dataset.themeOpt === mode ? "true" : "false");
    });
    const label = document.getElementById("theme-mode-label");
    if (label) {
      const names = {
        en: { system: "Auto", light: "Putty", dark: "Basalt", scheduled: "Scheduled" },
        zh: { system: "随系统", light: "腻子", dark: "玄武", scheduled: "定时" },
      };
      const lang = root.dataset.lang === "zh" ? "zh" : "en";
      label.textContent = names[lang][mode] || "Auto";
    }
    if (typeof window.onSanctuaryTheme === "function") {
      window.onSanctuaryTheme(resolved === "dark");
    }
  }

  function applyLang(lang, persist = true) {
    if (persist) sessionStorage.setItem(LANG_KEY, lang);
    root.dataset.lang = lang;
    root.lang = lang === "zh" ? "zh-CN" : "en";
    document.querySelectorAll("[data-en][data-zh]").forEach((el) => {
      el.textContent = lang === "zh" ? el.dataset.zh : el.dataset.en;
    });
    document.querySelectorAll("[data-placeholder-en][data-placeholder-zh]").forEach((el) => {
      el.setAttribute(
        "placeholder",
        lang === "zh" ? el.dataset.placeholderZh : el.dataset.placeholderEn,
      );
    });
    const langBtn = document.getElementById("lang-toggle");
    if (langBtn) langBtn.textContent = lang === "zh" ? "EN" : "中文";
    if (typeof window.moonsurfRepaintTierNote === "function") {
      window.moonsurfRepaintTierNote();
    }
    applyTheme(root.dataset.themeMode || "system", false);
  }

  const params = new URLSearchParams(window.location.search);
  const initMode = params.get("theme") || sessionStorage.getItem(THEME_KEY) || "system";
  const initLang = params.get("lang") || detectLang();
  root.dataset.themeMode = initMode;
  root.dataset.resolvedTheme = resolveTheme(initMode, sessionStorage.getItem(TZ_KEY) || defaultTz());
  root.dataset.lang = initLang;
  root.lang = initLang === "zh" ? "zh-CN" : "en";

  document.addEventListener("DOMContentLoaded", () => {
    const tzSelect = document.getElementById("tz-select");
    if (tzSelect) {
      const curTz = sessionStorage.getItem(TZ_KEY) || defaultTz();
      const zones = [
        curTz,
        "UTC",
        "Asia/Shanghai",
        "Asia/Tokyo",
        "Europe/London",
        "America/New_York",
        "America/Los_Angeles",
      ].filter((v, i, a) => v && a.indexOf(v) === i);
      tzSelect.innerHTML = zones.map((z) => `<option value="${z}">${z}</option>`).join("");
      tzSelect.value = curTz;
      tzSelect.addEventListener("change", () => {
        sessionStorage.setItem(TZ_KEY, tzSelect.value);
        applyTheme(root.dataset.themeMode || "system", false);
      });
    }

    const drawerBtn = document.getElementById("theme-trigger");
    const drawer = document.getElementById("theme-drawer");
    if (drawerBtn && drawer) {
      drawerBtn.addEventListener("click", (e) => {
        e.stopPropagation();
        drawer.classList.toggle("is-open");
      });
      document.addEventListener("click", (e) => {
        if (!drawer.contains(e.target) && e.target !== drawerBtn) {
          drawer.classList.remove("is-open");
        }
      });
      document.addEventListener("keydown", (e) => {
        if (e.key === "Escape") drawer.classList.remove("is-open");
      });
    }

    document.querySelectorAll("[data-theme-opt]").forEach((btn) => {
      btn.addEventListener("click", () => applyTheme(btn.dataset.themeOpt, true));
    });

    const langBtn = document.getElementById("lang-toggle");
    if (langBtn) {
      langBtn.addEventListener("click", () => {
        applyLang(root.dataset.lang === "zh" ? "en" : "zh", true);
      });
    }

    if (window.matchMedia) {
      window.matchMedia("(prefers-color-scheme: dark)").addEventListener("change", () => {
        if ((root.dataset.themeMode || "system") === "system") applyTheme("system", false);
      });
    }

    document.querySelectorAll("[data-copy]").forEach((btn) => {
      btn.addEventListener("click", async () => {
        const target = document.querySelector(btn.dataset.copy);
        if (!target) return;
        try {
          await navigator.clipboard.writeText(target.textContent.trim());
          const prev = btn.textContent;
          btn.textContent = root.dataset.lang === "zh" ? "已拓印" : "Copied";
          setTimeout(() => {
            btn.textContent = prev;
          }, 1200);
        } catch (_) {}
      });
    });

    const filter = document.getElementById("lexicon-filter");
    if (filter) {
      filter.addEventListener("input", () => {
        const q = filter.value.trim().toLowerCase();
        document.querySelectorAll(".ashlar").forEach((sec) => {
          let shown = 0;
          sec.querySelectorAll(".decl").forEach((row) => {
            const hit = !q || row.textContent.toLowerCase().includes(q);
            row.hidden = !hit;
            if (hit) shown += 1;
          });
          sec.hidden = shown === 0;
          if (q) sec.open = shown > 0;
        });
      });
    }

    const expand = document.getElementById("expand-all");
    if (expand) {
      const setAll = (open) => {
        document.querySelectorAll(".ashlar").forEach((sec) => {
          sec.open = open;
        });
        expand.textContent = open
          ? (root.dataset.lang === "zh" ? "收起全部子包" : "Collapse all packages")
          : (root.dataset.lang === "zh" ? "展开全部子包" : "Expand all packages");
      };
      expand.addEventListener("click", () => {
        setAll(!document.querySelector(".ashlar[open]"));
      });
    }

    const openHash = () => {
      if (!location.hash.startsWith("#pkg")) return;
      const target = document.querySelector(location.hash);
      if (target && target.tagName === "DETAILS") target.open = true;
    };
    document.querySelectorAll('.toc a[href^="#pkg"]').forEach((link) => {
      link.addEventListener("click", () => {
        const target = document.querySelector(link.getAttribute("href"));
        if (target && target.tagName === "DETAILS") target.open = true;
      });
    });
    openHash();
    window.addEventListener("hashchange", openHash);

    applyLang(initLang, false);
    applyTheme(initMode, false);
  });

  document.addEventListener("dragstart", (e) => {
    if (!(e.target && e.target.closest && e.target.closest("[draggable='true']"))) {
      e.preventDefault();
    }
  });

  document.addEventListener("keydown", (e) => {
    const ctrlA =
      (e.ctrlKey || e.metaKey) && !e.altKey && !e.shiftKey && String(e.key).toLowerCase() === "a";
    if (!ctrlA) return;
    const t = e.target;
    if (t && (t.tagName === "INPUT" || t.tagName === "TEXTAREA" || t.isContentEditable)) return;
    const sel = window.getSelection && window.getSelection();
    const anchor = sel && sel.anchorNode
      ? (sel.anchorNode.nodeType === 1 ? sel.anchorNode : sel.anchorNode.parentElement)
      : null;
    const pre = anchor && anchor.closest ? anchor.closest("pre") : null;
    if (pre && sel && !sel.isCollapsed) {
      e.preventDefault();
      const range = document.createRange();
      range.selectNodeContents(pre);
      sel.removeAllRanges();
      sel.addRange(range);
      return;
    }
    e.preventDefault();
  });
})();
