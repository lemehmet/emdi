# Third-party notices

Emdi is Apache-2.0. It builds on the following work, each under its own
licence. All of it is JavaScript and CSS that runs in the page a document is
shown in, bundled unmodified in `Vendor/WebLibs` at the versions
`scripts/vendor-web.sh` pins; each licence's text is in
`Vendor/WebLibs/licenses` and ships inside the app.

| Project | Version | Licence | Used for |
|---|---|---|---|
| [markdown-it](https://github.com/markdown-it/markdown-it) | 15.0.3 | MIT | Parsing markdown |
| [markdown-it-footnote](https://github.com/markdown-it/markdown-it-footnote) | 4.0.0 | MIT | Footnotes |
| [markdown-it-task-lists](https://github.com/revin/markdown-it-task-lists) | 2.1.1 | ISC | Task lists |
| [DOMPurify](https://github.com/cure53/DOMPurify) | 3.5.1 | Apache-2.0 (dual-licensed MPL-2.0 or Apache-2.0) | Sanitizing the HTML a document contains |
| [highlight.js](https://github.com/highlightjs/highlight.js) | 11.12.0 | BSD-3-Clause | Syntax highlighting, and the code themes |
| [Mermaid](https://github.com/mermaid-js/mermaid) | 12.4.1 | MIT | Diagrams |

`mermaid.min.js` is a single bundle that includes Mermaid's own dependencies
(among them D3, dagre, Cytoscape, KaTeX and a copy of DOMPurify), each under
its own permissive licence as recorded in Mermaid's distribution.

## Themes

The code themes are highlight.js's stylesheets, some of them from the
[base16](https://github.com/tinted-theming/schemes) collection; each file
names its author. The page colours that go with them follow the published
palettes of the themes they are named for: GitHub (Primer), Solarized (Ethan
Schoonover), One (Atom), Gruvbox (Pavel Pertsev), Tokyo Night (enkia), Rosé
Pine, Dracula, Nord (Arctic Ice Studio), Monokai (Wimer Hazenberg), Night Owl
(Sarah Drasner) and Xcode.

## Icon

The app icon redraws the [Markdown mark](https://github.com/dcurtis/markdown-mark)
by Dustin Curtis (CC0).
