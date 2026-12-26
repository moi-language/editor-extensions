#!/bin/sh
# Install the Snovalang VS Code extension from the pinned GitHub release.
#
#   sh install.sh vscode
#
# The script downloads snovalang.vsix and runs:
#   code --install-extension snovalang.vsix
set -eu

URL="${SNOVA_VSCODE_VSIX_URL:-https://github.com/moislang/snova-lsp/releases/download/v1.2.0-beta.1/snovalang.vsix}"
case "$0" in
  */install-vscode.sh|install-vscode.sh)
    root=$(CDPATH= cd "$(dirname "$0")" && pwd)
    if [ "${MOIS_SKIP_LSP_INSTALL:-}" != 1 ]; then
      MOIS_INSTALL_ONLY=1 sh "$root/vscode/bootstrap/server.sh"
    fi ;;
esac
tmp=$(mktemp -d)
dest="$tmp/snovalang.vsix"

if ! command -v curl >/dev/null 2>&1; then
  echo "curl is required to download snovalang.vsix" >&2
  exit 1
fi

echo "Downloading $URL"
if ! curl -fL --retry 3 -o "$dest" "$URL"; then
  echo "Could not download snovalang.vsix from $URL" >&2
  rm -rf "$tmp"
  exit 1
fi

if [ -z "${SNOVA_VSCODE_VSIX_URL:-}" ]; then
  if command -v sha256sum >/dev/null; then sum=$(sha256sum < "$dest")
  else sum=$(shasum -a 256 < "$dest"); fi
  [ "${sum%% *}" = "bd076f03d14234b21125843e2c9ad14f2354f167055fee3f08ff1b5a1f9c6039" ] || { echo "Invalid editor package SHA-256" >&2; exit 1; }
fi
cli="${VSCODE_CLI:-}"
if [ -z "$cli" ]; then
  if command -v code >/dev/null 2>&1; then
    cli="code"
  fi
fi

if [ -z "$cli" ]; then
  echo "Saved $dest"
  echo "The \`code\` command is not on PATH. In VS Code, run \"Extensions: Install from VSIX...\" and select that file." >&2
  echo "Or install the shell command, then run: code --install-extension \"$dest\"" >&2
  exit 1
fi

trap 'rm -rf "$tmp"' EXIT
echo "Running $cli --install-extension $dest"
"$cli" --install-extension "$dest"
echo "Snovalang is installed. Reload the window if the editor was already open."
echo "Diagnostics, completion, and navigation come from mois-lsp."
