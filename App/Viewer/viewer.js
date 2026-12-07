// The page's script. The app loads the shell (Core's PageShell), then calls
// emdi.render(markdown, options) and, when a setting changes,
// emdi.applySettings(options). The markdown always arrives as a value, never
// as part of a script.
//
// What a document says is shown, never run: markdown-it's HTML goes through
// DOMPurify before it reaches the page, and the page's Content-Security-Policy
// allows no script that is not the app's own.
(() => {
  "use strict";

  const APP = "emdi://app/";
  const content = () => document.getElementById("content");

  let options = null;
  let mermaidLoading = null;
  let renderCount = 0;

  // ---- markdown ----------------------------------------------------------

  const md = window
    .markdownit({
      html: true,
      linkify: true,
      highlight(code, language) {
        const name = (language || "").toLowerCase();
        if (name && name !== "mermaid" && hljs.getLanguage(name)) {
          try {
            return hljs.highlight(code, { language: name, ignoreIllegals: true }).value;
          } catch (_) {
            /* shown unhighlighted */
          }
        }
        return ""; // markdown-it escapes it
      },
    })
    .use(window.markdownitFootnote)
    .use(window.markdownitTaskLists, { enabled: false });

  // Task-list checkboxes are the only form control a document may show.
  DOMPurify.addHook("afterSanitizeAttributes", (node) => {
    if (node.tagName !== "INPUT") return;
    if (node.getAttribute("type") === "checkbox") node.setAttribute("disabled", "");
    else node.remove();
  });

  const sanitize = (html) =>
    DOMPurify.sanitize(html, {
      FORBID_TAGS: ["style", "form", "button", "select", "textarea", "dialog"],
      FORBID_ATTR: ["srcset", "ping", "autofocus"],
      RETURN_DOM_FRAGMENT: true,
    });

  // A leading YAML block (--- … ---) is metadata, not a rule and a heading.
  function splitFrontMatter(text) {
    const match = /^﻿?---[ \t]*\r?\n([\s\S]*?)\r?\n(?:---|\.\.\.)[ \t]*(?:\r?\n|$)/.exec(text);
    if (!match || !/^[\w-]+\s*:/m.test(match[1])) return { frontMatter: null, body: text };
    return { frontMatter: match[1], body: text.slice(match[0].length) };
  }

  // ---- after parsing -----------------------------------------------------

  // GitHub's rule for a heading's anchor, so links written for GitHub work.
  function slug(text, used) {
    const base = text
      .trim()
      .toLowerCase()
      .replace(/[^\p{L}\p{N}\p{M}\s_-]/gu, "")
      .replace(/\s/g, "-");
    let candidate = base;
    for (let n = 1; used.has(candidate); n++) candidate = `${base}-${n}`;
    used.add(candidate);
    return candidate;
  }

  function addHeadingAnchors(root) {
    const used = new Set();
    // A document's own ids (footnotes, raw HTML) keep theirs.
    root.querySelectorAll("[id]").forEach((el) => used.add(el.id));
    root.querySelectorAll("h1, h2, h3, h4, h5, h6").forEach((heading) => {
      if (!heading.id) heading.id = slug(heading.textContent, used);
    });
  }

  const ALERTS = { NOTE: "Note", TIP: "Tip", IMPORTANT: "Important", WARNING: "Warning", CAUTION: "Caution" };

  // GitHub's alerts: a quote whose first line is [!NOTE] and the like.
  function markAlerts(root) {
    root.querySelectorAll("blockquote").forEach((quote) => {
      const first = quote.firstElementChild;
      if (!first || first.tagName !== "P") return;
      const node = first.firstChild;
      if (!node || node.nodeType !== Node.TEXT_NODE) return;
      const match = /^\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\][ \t]*(\n|$)/.exec(node.textContent);
      if (!match) return;
      node.textContent = node.textContent.slice(match[0].length);
      if (node.textContent === "" && node.nextSibling && node.nextSibling.tagName === "BR") node.nextSibling.remove();
      if (first.textContent.trim() === "" && !first.querySelector("img")) first.remove();
      const kind = match[1];
      quote.classList.add("alert", `alert-${kind.toLowerCase()}`);
      const title = document.createElement("p");
      title.className = "alert-title";
      title.textContent = ALERTS[kind];
      quote.prepend(title);
    });
  }

  function prepareCode(root) {
    root.querySelectorAll("pre > code").forEach((code) => {
      const language = [...code.classList].find((c) => c.startsWith("language-"));
      if (language === "language-mermaid") {
        const holder = document.createElement("div");
        holder.className = "mermaid-diagram";
        holder.dataset.source = code.textContent;
        code.parentElement.replaceWith(holder);
        return;
      }
      code.classList.add("hljs");
      const button = document.createElement("button");
      button.className = "copy-code";
      button.type = "button";
      button.textContent = "Copy";
      button.addEventListener("click", () => {
        // By selection: the page is not a secure context, so it has no
        // navigator.clipboard.
        const selection = window.getSelection();
        const range = document.createRange();
        range.selectNodeContents(code);
        selection.removeAllRanges();
        selection.addRange(range);
        const copied = document.execCommand("copy");
        selection.removeAllRanges();
        button.textContent = copied ? "Copied" : "Not copied";
        setTimeout(() => (button.textContent = "Copy"), 1200);
      });
      code.parentElement.append(button);
    });
  }

  // Wide tables scroll on their own instead of widening the page.
  function wrapTables(root) {
    root.querySelectorAll("table").forEach((table) => {
      // At the top of the fragment a table has no parent element.
      if (table.parentElement && table.parentElement.classList.contains("table-scroll")) return;
      const wrapper = document.createElement("div");
      wrapper.className = "table-scroll";
      table.replaceWith(wrapper);
      wrapper.append(table);
    });
  }

  const isRemote = (src) => /^(https?:)?\/\//i.test(src || "");

  // With remote images off the policy refuses them anyway; this says so in
  // place of a broken-image mark, and never starts the request.
  function holdRemoteImages(root) {
    if (options && options.remoteImages) return;
    root.querySelectorAll("img").forEach((image) => {
      const src = image.getAttribute("src");
      if (!isRemote(src)) return;
      const note = document.createElement("span");
      note.className = "remote-image";
      note.title = src;
      note.textContent = image.getAttribute("alt") || "Remote image";
      image.replaceWith(note);
    });
  }

  // ---- mermaid -----------------------------------------------------------

  function loadMermaid() {
    if (!mermaidLoading) {
      mermaidLoading = new Promise((resolve, reject) => {
        const script = document.createElement("script");
        script.src = `${APP}WebLibs/mermaid.min.js`;
        script.onload = () => resolve(window.mermaid);
        script.onerror = () => reject(new Error("mermaid did not load"));
        document.head.append(script);
      });
    }
    return mermaidLoading;
  }

  function mermaidConfig() {
    const theme = options.theme;
    return {
      startOnLoad: false,
      securityLevel: "strict",
      theme: "base",
      fontFamily: options.bodyFont,
      themeVariables: {
        darkMode: theme.dark,
        background: theme.background,
        primaryColor: theme.codeBackground,
        primaryTextColor: theme.text,
        primaryBorderColor: theme.muted,
        secondaryColor: theme.codeBackground,
        tertiaryColor: theme.background,
        lineColor: theme.muted,
        textColor: theme.text,
        mainBkg: theme.codeBackground,
        nodeBorder: theme.muted,
        clusterBkg: theme.background,
        clusterBorder: theme.border,
        titleColor: theme.text,
        edgeLabelBackground: theme.background,
        noteBkgColor: theme.codeBackground,
        noteTextColor: theme.text,
        noteBorderColor: theme.border,
        fontFamily: options.bodyFont,
      },
    };
  }

  // Draws every diagram from its source: after a render, and again when the
  // theme or font changes, since a drawn diagram has its colours baked in.
  async function drawDiagrams() {
    const holders = [...document.querySelectorAll(".mermaid-diagram")];
    if (holders.length === 0) return 0;
    const run = renderCount;
    let mermaid;
    try {
      mermaid = await loadMermaid();
    } catch (error) {
      holders.forEach((holder) => showDiagramError(holder, error));
      return 0;
    }
    mermaid.initialize(mermaidConfig());
    let drawn = 0;
    for (const [index, holder] of holders.entries()) {
      if (run !== renderCount) return drawn; // a newer render owns the page
      try {
        const { svg } = await mermaid.render(`mermaid-${run}-${index}`, holder.dataset.source);
        holder.innerHTML = svg;
        holder.classList.remove("mermaid-error");
        drawn++;
      } catch (error) {
        showDiagramError(holder, error);
      }
      // mermaid leaves its measuring element behind when a diagram fails.
      document.querySelectorAll(`body > [id^="dmermaid-${run}-"], body > #mermaid-${run}-${index}`).forEach((el) => el.remove());
    }
    return drawn;
  }

  function showDiagramError(holder, error) {
    holder.classList.add("mermaid-error");
    holder.innerHTML = "";
    const message = document.createElement("p");
    message.textContent = `Diagram not drawn: ${String((error && error.message) || error).split("\n")[0]}`;
    const source = document.createElement("pre");
    source.textContent = holder.dataset.source;
    holder.append(message, source);
  }

  // ---- settings ----------------------------------------------------------

  function applyStyle() {
    const theme = options.theme;
    const style = document.documentElement.style;
    style.setProperty("--background", theme.background);
    style.setProperty("--text", theme.text);
    style.setProperty("--muted", theme.muted);
    style.setProperty("--link", theme.link);
    style.setProperty("--border", theme.border);
    style.setProperty("--code-background", theme.codeBackground);
    style.setProperty("--body-font", options.bodyFont);
    style.setProperty("--code-font", options.codeFont);
    style.setProperty("--font-size", `${options.fontSize}px`);
    style.setProperty("--max-width", options.maxWidth);
    style.colorScheme = theme.dark ? "dark" : "light";
    document.documentElement.toggleAttribute("data-dark", theme.dark);
    const href = `${APP}WebLibs/hljs/${theme.codeStyle}.min.css`;
    const link = document.getElementById("code-style");
    if (link.getAttribute("href") !== href) link.setAttribute("href", href);
  }

  // ---- what the app calls --------------------------------------------------

  async function render(text, newOptions) {
    options = newOptions;
    renderCount++;
    applyStyle();

    const { frontMatter, body } = splitFrontMatter(text);
    const fragment = sanitize(md.render(body));
    addHeadingAnchors(fragment);
    markAlerts(fragment);
    prepareCode(fragment);
    wrapTables(fragment);
    holdRemoteImages(fragment);

    if (frontMatter !== null) {
      const details = document.createElement("details");
      details.className = "front-matter";
      const summary = document.createElement("summary");
      summary.textContent = "Front matter";
      const pre = document.createElement("pre");
      const code = document.createElement("code");
      code.className = "hljs";
      code.innerHTML = hljs.highlight(frontMatter, { language: "yaml", ignoreIllegals: true }).value;
      pre.append(code);
      details.append(summary, pre);
      fragment.prepend(details);
    }

    // A reload after the file changed keeps the reader's place.
    const scroll = window.scrollY;
    content().replaceChildren(fragment);
    window.scrollTo(0, scroll);

    const diagrams = await drawDiagrams();
    return { diagrams, headings: document.querySelectorAll("#content :is(h1,h2,h3,h4,h5,h6)").length };
  }

  async function applySettings(newOptions) {
    const previous = options;
    options = newOptions;
    applyStyle();
    const redraw =
      !previous ||
      previous.theme.id !== newOptions.theme.id ||
      previous.bodyFont !== newOptions.bodyFont;
    if (redraw) {
      renderCount++;
      await drawDiagrams();
    }
  }

  // A link to a place in the page that is not there yet under that exact
  // spelling: GitHub lower-cases anchors, authors often do not.
  document.addEventListener("click", (event) => {
    const anchor = event.target.closest && event.target.closest("a[href^='#']");
    if (!anchor) return;
    let name = anchor.getAttribute("href").slice(1);
    try {
      name = decodeURIComponent(name);
    } catch (_) {
      /* used as written */
    }
    const target = document.getElementById(name) || document.getElementById(name.toLowerCase());
    if (target) {
      event.preventDefault();
      target.scrollIntoView();
    }
  });

  window.emdi = { render, applySettings };
})();
