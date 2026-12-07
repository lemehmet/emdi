# Contributing to Emdi

Thanks for your interest. Contributions and bug reports are both welcome.

## Dev setup

Requirements: Xcode 27 and [mise](https://mise.jdx.dev).

```sh
mise install                                             # installs the pinned Tuist
mise exec -- tuist generate                              # generates and opens the workspace
mise exec -- tuist test EmdiCore --no-selective-testing  # logic
mise exec -- tuist test Emdi --no-selective-testing      # the page, in a real web view
```

The `.xcodeproj` and `.xcworkspace` are generated from `Project.swift` and are
never committed. Change the manifest, not the project.

## How it is put together

- `Core/` is `EmdiCore`: Foundation only, with Swift Testing tests. The
  themes, the settings, what a link may do, which files the page may load,
  the page's HTML shell and its Content-Security-Policy.
- `App/Sources` is the AppKit app: an `NSDocument` per file, a window around
  one `WKWebView`, the file watcher, menus and settings.
- `App/Viewer` is the page's own script and stylesheet.
- `Vendor/WebLibs` is the JavaScript the page runs (markdown-it, DOMPurify,
  highlight.js, Mermaid), committed at pinned versions.
- `App/Tests` runs hosted by the app: the page drawn by a real web view from
  the app's bundle.

## The checks

CI runs on macOS: the release-script tests, the vendored libraries' checksums,
`tuist generate`, the `EmdiCore` tests, the hosted app tests and a build of
the app.

## What review will ask about

**A document is shown, never run.** [`SECURITY.md`](SECURITY.md) lists the
promises. A change that loosens the sanitizer, the Content-Security-Policy,
what `PageResource` serves or what `LinkAction` does needs a very good reason
and a test.

**Emdi is a viewer.** It never writes to a document. Editing, a file browser,
a project sidebar and export formats are out of scope.

**No network access.** Remote images, when the user turns them on, are the
only thing that may reach the network. No analytics, no update check.

**No entitlements.** The app ships with the hardened runtime and none; the
release workflow fails if one appears.

**Logic lives in `EmdiCore`, with tests.** If a change adds a decision to the
app or to `viewer.js` that could be made in Core, expect to be asked to move
it. What can only be seen in a web view gets a test in `App/Tests`.

**Dependencies are argued for, not added.** There are no Swift packages. A
new JavaScript library is vendored through `scripts/vendor-web.sh` at a pinned
version, listed in `THIRD_PARTY_NOTICES.md`, and never loaded from a CDN.

**Comments explain the decision, not the code.** Why this ordering, why this is
refused, what breaks if it changes.

## Updating a vendored library

Change its version in `scripts/vendor-web.sh`, run the script (it needs `npm`
and rewrites `Vendor/WebLibs` and its `SHA256SUMS`), run both test suites,
and update the version in `THIRD_PARTY_NOTICES.md`. Adding a theme means
adding its stylesheet to the script's `THEMES` and its colours to
`Core/Sources/Theme.swift`; a test keeps the two in step.

## Pull requests

1. Branch off `main`; do not push to `main` directly.
2. Keep them focused, and include tests for new behaviour.
3. Automated review runs at most two rounds per PR. Anything raised after the
   second round is either declined with a reason or becomes a follow-up
   issue, not another fix commit, and the PR is labelled `review-capped`,
   which stops further rounds.
4. Add a line to `CHANGELOG.md` under **Unreleased** for anything a user would
   notice.

## Releasing

A `v*` tag runs `.github/workflows/release.yml`: a universal build signed with
Developer ID, notarized and stapled, a GitHub release, and the cask rendered
into [lemehmet/homebrew-emdi](https://github.com/lemehmet/homebrew-emdi).
Running the workflow by hand with a tag or branch is a dry run of the build,
signing and notarization that publishes nothing.

It needs, in this repository's Actions settings:

| Name | Kind | What |
|---|---|---|
| `APPLE_TEAM_ID` | variable | The Apple Developer team ID |
| `DEVELOPER_ID_P12_BASE64` | secret | The Developer ID Application certificate and its private key, exported from Keychain Access as `.p12`, then `base64 -i cert.p12` |
| `DEVELOPER_ID_P12_PASSWORD` | secret | The password chosen for that export |
| `ASC_KEY_ID`, `ASC_ISSUER_ID` | secrets | An App Store Connect API key (Users and Access ▸ Integrations), used by `notarytool` |
| `ASC_KEY_CONTENT` | secret | That key's `.p8` file, `base64 -i AuthKey_XXXX.p8` |
| `HOMEBREW_TAP_DEPLOY_KEY` | secret | The private half of a write deploy key on the tap repository |

The app has no entitlements, so there is no provisioning profile.

To cut a release: move **Unreleased** in `CHANGELOG.md` under a
`## vX.Y.Z — YYYY-MM-DD` heading (the release workflow refuses a tag without
one), merge that, then `git tag vX.Y.Z && git push origin vX.Y.Z`.
