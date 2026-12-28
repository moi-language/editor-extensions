#!/bin/sh
# stdout belongs to the LSP connection, including on the first launch.
set -eu
server=$(command -v mois-lsp || :)
if [ -z "$server" ]; then server="$HOME/.local/bin/mois-lsp"; fi
if [ ! -x "$server" ]; then
    case "$(uname -s)-$(uname -m)" in
        Linux-x86_64|Linux-amd64) host=linux-x86_64; sha=13d7a5c975e928de6973dcd786a2f62a9ec9a220e0f451c12f5105f72465fe27 ;;
        Linux-arm64|Linux-aarch64) host=linux-aarch64; sha=52e7cfe3d0a9359dcf0d490d2cc3acac0284d6e91bd273a06c7b08f62f891f5c ;;
        Darwin-arm64|Darwin-aarch64) host=darwin-aarch64; sha=870011061ae831a6eafeef54db812b9252f77df18b0c3ddedc612030e69c39ff ;;
        *) echo 'No matching mois-lsp release. Configure a compatible server path.' >&2; exit 1 ;;
    esac
    (
        umask 077
        bin="$HOME/.local/bin"
        mkdir -p "$bin"
        tmp=$(mktemp -d "$bin/.mois-lsp.XXXXXXXX")
        trap 'rm -rf "$tmp"' EXIT
        url="https://github.com/moi-language/moi-lsp/releases/download/v1.2.0-beta.2/mois-lsp-$host.tar.gz"
        curl --proto '=https' --proto-redir '=https' --max-time 120 -fsSL --retry 2 -o "$tmp/archive" "$url"
        if command -v sha256sum >/dev/null; then sum=$(sha256sum < "$tmp/archive")
        else sum=$(shasum -a 256 < "$tmp/archive"); fi
        [ "${sum%% *}" = "$sha" ] || { echo 'mois-lsp SHA-256 mismatch'; exit 1; }
        tar -xzf "$tmp/archive" -C "$tmp" mois-lsp
        chmod 700 "$tmp/mois-lsp"
        "$tmp/mois-lsp" --self-test
        # A concurrent editor may already have installed its verified copy.
        ln "$tmp/mois-lsp" "$server" || test -x "$server"
    ) </dev/null >&2
fi
if [ "${MOIS_INSTALL_ONLY:-}" = 1 ]; then exit 0; fi
exec "$server" "$@"
