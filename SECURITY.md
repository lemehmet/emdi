# Security Policy

## Reporting a vulnerability

Please report security issues privately through GitHub's **"Report a
vulnerability"** (Security ▸ Advisories) on this repository. Do not open a public
issue for an undisclosed vulnerability. We aim to acknowledge within a few days
and will agree a fix and disclosure timeline with you.

## Security model

Emdi opens files other people wrote: a README from a repository just cloned, a
document from an email. Markdown may contain any HTML, so the posture is
shaped around one rule, **a document is shown, never run**. Each point below
is enforced in code, and the sanitizer, the policy, what the page may load
and what a link may do are each pinned by tests.

- **Emdi never writes to a document.** There is no save, no autosave and no
  edit; the file is read, and read again when it changes.
- **The document's HTML is sanitized.** markdown-it's output passes through
  DOMPurify before it reaches the page: scripts, event handlers, `javascript:`
  links, forms, `<style>` blocks and frames are removed. Task-list checkboxes,
  disabled, are the only form control left.
- **Behind the sanitizer, a Content-Security-Policy.** The page may run
  scripts only from the app's own bundle: no inline script, no `eval`, no
  script from disk or the network. So a sanitizer bypass still has nothing it
  can execute. The policy is in `Core/Sources/PageShell.swift`.
- **The page reaches nothing but through the app.** Pages are not loaded from
  `file:`. Every request goes to the app (`Core/Sources/PageAddress.swift`),
  which answers with its own bundled scripts and styles, the document, and
  image files (by extension) that the document refers to. Nothing else on
  disk is served to the page, whatever the markdown says.
- **No network request unless you ask.** Remote images are off by default;
  with them off, the policy refuses every network load, so opening a
  document cannot tell anyone you opened it. Turning on **Load Remote
  Images** allows `http:` and `https:` images and nothing else. The app
  itself makes no request ever: no analytics, no crash reporter, no update
  check.
- **Links act only when clicked, and only in three ways.** Another markdown
  file opens in Emdi. A web or mail address is handed to your browser or mail
  app. Any other local file is shown in Finder, never opened: a document
  cannot make a click launch an application or a script. Every other kind of
  link is ignored. The rule is `Core/Sources/LinkPolicy.swift`.
- **Diagrams are drawn in Mermaid's strict mode**, which sanitizes labels and
  disables click handlers in diagrams.
- **Nothing a page stores is kept.** Each window uses a non-persistent
  WebKit data store.

### What Emdi does not have

- **No App Sandbox.** A sandboxed viewer handed one file cannot read the
  images beside it without asking for the folder, every time. Emdi instead
  runs with the hardened runtime and **no entitlements at all**, which the
  release workflow checks on the signed app; it asks for no permission
  (files, camera, automation or otherwise). The code that touches a
  document's content runs in WebKit's own sandboxed web-content process.
- **No bundled updater.** `brew upgrade` updates it.

### The bundled libraries

markdown-it, DOMPurify, highlight.js and Mermaid are committed to the
repository at pinned versions (`scripts/vendor-web.sh`), with checksums that
CI verifies, and the release workflow confirms the signed app carries those
same bytes. A vulnerability in one of them that affects Emdi is in scope
here.

## Supported versions

Only the latest release receives fixes.
