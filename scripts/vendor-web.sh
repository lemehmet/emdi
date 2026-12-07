#!/usr/bin/env bash
# Fetches the JavaScript the viewer page runs, at pinned versions, from the
# npm registry into Vendor/WebLibs. The result is committed: a build never
# reaches the network, and neither does the app.
#
#   scripts/vendor-web.sh          fetch and rewrite Vendor/WebLibs
#   scripts/vendor-web.sh --check  confirm Vendor/WebLibs matches SHA256SUMS
#
# To update a library: change its version here, run the script, run the tests,
# and update THIRD_PARTY_NOTICES.md.
set -euo pipefail

MARKDOWN_IT=15.0.3
MARKDOWN_IT_FOOTNOTE=4.0.0
MARKDOWN_IT_TASK_LISTS=2.1.1
DOMPURIFY=3.5.1
HIGHLIGHTJS=11.12.0
MERMAID=12.4.1

# highlight.min.js carries the common languages; these are added to it.
EXTRA_LANGUAGES=(
  dockerfile nginx powershell protobuf scala haskell elixir erlang dart groovy
  gradle cmake clojure latex properties http x86asm vim awk pgsql ocaml fsharp
  julia matlab nix lisp scheme apache dos applescript
)

# The code themes the app offers (Core/Sources/Theme.swift names the same files).
THEMES=(
  github github-dark atom-one-light atom-one-dark tokyo-night-light
  tokyo-night-dark rose-pine-dawn rose-pine nord monokai night-owl xcode
  base16/solarized-light base16/solarized-dark base16/gruvbox-light-medium
  base16/gruvbox-dark-medium base16/dracula
)

root="$(cd "$(dirname "$0")/.." && pwd)"
out="$root/Vendor/WebLibs"

if [ "${1:-}" = "--check" ]; then
  cd "$out" && shasum -a 256 -c SHA256SUMS
  exit
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

fetch() { # fetch <package@version> <directory name>
  mkdir "$work/$2"
  ( cd "$work" && npm pack --silent --ignore-scripts "$1" >/dev/null && tar -xzf ./*.tgz -C "$2" && rm ./*.tgz )
}

fetch "markdown-it@$MARKDOWN_IT" markdown-it
fetch "markdown-it-footnote@$MARKDOWN_IT_FOOTNOTE" footnote
fetch "markdown-it-task-lists@$MARKDOWN_IT_TASK_LISTS" task-lists
fetch "dompurify@$DOMPURIFY" dompurify
fetch "@highlightjs/cdn-assets@$HIGHLIGHTJS" hljs
fetch "mermaid@$MERMAID" mermaid

rm -rf "$out"
mkdir -p "$out/hljs" "$out/licenses"

cp "$work/markdown-it/package/dist/browser/markdown-it.umd.min.js" "$out/markdown-it.min.js"
cp "$work/footnote/package/dist/markdown-it-footnote.min.js" "$out/"
cp "$work/task-lists/package/dist/markdown-it-task-lists.min.js" "$out/"
cp "$work/dompurify/package/dist/purify.min.js" "$out/"
cp "$work/mermaid/package/dist/mermaid.min.js" "$out/"

# One file: the common build, then each extra language registering itself.
{
  cat "$work/hljs/package/highlight.min.js"
  for language in "${EXTRA_LANGUAGES[@]}"; do
    echo
    cat "$work/hljs/package/languages/$language.min.js"
  done
} > "$out/highlight.min.js"

for theme in "${THEMES[@]}"; do
  cp "$work/hljs/package/styles/$theme.min.css" "$out/hljs/$(basename "$theme").min.css"
done

cp "$work/markdown-it/package/LICENSE" "$out/licenses/markdown-it.txt"
cp "$work/footnote/package/LICENSE" "$out/licenses/markdown-it-footnote.txt"
cp "$work/task-lists/package/LICENSE" "$out/licenses/markdown-it-task-lists.txt"
cp "$work/dompurify/package/LICENSE" "$out/licenses/dompurify.txt"
cp "$work/hljs/package/LICENSE" "$out/licenses/highlight.js.txt"
cp "$work/mermaid/package/LICENSE" "$out/licenses/mermaid.txt"

cat > "$out/VERSIONS" <<EOF
markdown-it $MARKDOWN_IT
markdown-it-footnote $MARKDOWN_IT_FOOTNOTE
markdown-it-task-lists $MARKDOWN_IT_TASK_LISTS
dompurify $DOMPURIFY
highlight.js $HIGHLIGHTJS
mermaid $MERMAID
EOF

( cd "$out" && find . -type f ! -name SHA256SUMS | LC_ALL=C sort | xargs shasum -a 256 > SHA256SUMS )
echo "Vendor/WebLibs written:"
du -sh "$out"
