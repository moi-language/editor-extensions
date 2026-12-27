#!/bin/sh
# Install the prebuilt Snovalang Zed extension from the pinned GitHub release.
set -eu

URL="${SNOVA_ZED_URL:-https://github.com/moislang/moi-lsp/releases/download/v1.2.0-beta.2/snovalang-zed.tar.gz}"
case "$0" in
  */install-zed.sh|install-zed.sh)
    root=$(CDPATH= cd "$(dirname "$0")" && pwd)
    if [ "${MOIS_SKIP_LSP_INSTALL:-}" != 1 ]; then
      MOIS_INSTALL_ONLY=1 sh "$root/vscode/bootstrap/server.sh"
    fi ;;
esac

command -v curl >/dev/null 2>&1 || { echo "curl is required" >&2; exit 1; }
command -v tar >/dev/null 2>&1 || { echo "tar is required" >&2; exit 1; }

case "$(uname -s)" in
  Darwin) ext_root="$HOME/Library/Application Support/Zed/extensions" ;;
  Linux) ext_root="${XDG_DATA_HOME:-$HOME/.local/share}/zed/extensions" ;;
  MINGW*|MSYS*|CYGWIN*)
    ext_root="${LOCALAPPDATA:-$HOME/AppData/Local}/Zed/extensions" ;;
  *) echo "Unsupported operating system: $(uname -s)" >&2; exit 1 ;;
esac

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fL --retry 3 -o "$tmp/snovalang-zed.tar.gz" "$URL"
if [ -z "${SNOVA_ZED_URL:-}" ]; then
  if command -v sha256sum >/dev/null; then sum=$(sha256sum < "$tmp/snovalang-zed.tar.gz")
  else sum=$(shasum -a 256 < "$tmp/snovalang-zed.tar.gz"); fi
  [ "${sum%% *}" = "f4280e38dfdd9b1e0f510b9e97a475143bb4639408ca4ed0a2d29040202626ab" ] || { echo "Invalid editor package SHA-256" >&2; exit 1; }
fi
tar -xzf "$tmp/snovalang-zed.tar.gz" -C "$tmp"
package="$tmp/snovalang"

for relative in \
  extension.toml extension.wasm \
  grammars/snovalang.wasm grammars/snovalang_manifest.wasm \
  languages/snovalang/config.toml languages/snovalang/highlights.scm \
  languages/snovalang_manifest/config.toml languages/snovalang_manifest/highlights.scm; do
  [ -s "$package/$relative" ] || { echo "Archive is incomplete: $relative" >&2; exit 1; }
done
# Older release archives bundled the language server. Remove that obsolete
# payload during migration; the current extension resolves mois-lsp on PATH.
if [ -d "$package/server" ]; then rm -rf "$package/server"; fi

installed="$ext_root/installed/snovalang"
mkdir -p "$ext_root/installed"
backup="$installed.backup.$$"
if [ -e "$installed" ]; then mv "$installed" "$backup"; fi
if ! mv "$package" "$installed"; then
  [ ! -e "$backup" ] || mv "$backup" "$installed"
  echo "Could not move the validated extension into $installed" >&2
  exit 1
fi
rm -rf "$backup"
rm -f "$ext_root/index.json"

echo "Installed Snovalang to $installed"
echo "Make sure the server directory is on the editor PATH."
echo "Restart Zed, or run \"zed: reload extensions\" from the command palette."
