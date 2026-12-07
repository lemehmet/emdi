# The cask served from lemehmet/homebrew-emdi. This file is the template: the
# release workflow substitutes the underscore-fenced placeholders and pushes
# the result to the tap's Casks/, so a change to the cask is made here, never
# in the tap repository.
#
# The app it installs is signed with Developer ID, notarized and stapled by
# the same workflow, so Gatekeeper opens it without prompting.
cask "emdi" do
  version "__VERSION__"
  sha256 "__SHA256__"

  url "https://github.com/lemehmet/emdi/releases/download/v#{version}/Emdi-#{version}.zip"
  name "Emdi"
  desc "Read-only Markdown viewer with code highlighting and Mermaid diagrams"
  homepage "https://github.com/lemehmet/emdi"

  depends_on macos: :tahoe

  app "Emdi.app"

  # Settings and window positions; the pages themselves keep nothing on disk.
  zap trash: [
    "~/Library/Caches/com.lemehmet.emdi",
    "~/Library/HTTPStorages/com.lemehmet.emdi",
    "~/Library/Preferences/com.lemehmet.emdi.plist",
    "~/Library/Saved Application State/com.lemehmet.emdi.savedState",
    "~/Library/WebKit/com.lemehmet.emdi",
  ]
end
