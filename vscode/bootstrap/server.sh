#!/bin/sh
# stdout belongs to the LSP connection, including on the first launch.
set -eu
server=$(command -v mois-lsp || :)
if [ -z "$server" ]; then server="$HOME/.local/bin/mois-lsp"; fi
if [ ! -x "$server" ]; then
    case "$(uname -s)-$(uname -m)" in
        Linux-x86_64|Linux-amd64) host=linux-x86_64; sha=63612159cf8d7b37e055810a0ca7ee27b4fdf1501bc342b65f413b71ad599da2 ;;
        Linux-arm64|Linux-aarch64) host=linux-aarch64; sha=b3a81f21726a6f10d62bc5389b21d9aaa9b015e08bfe1023a75218cef8c1360c ;;
        Darwin-arm64|Darwin-aarch64) host=darwin-aarch64; sha=d9a7155e331421ef840b8a18f60b9ced7ef60c55c4fe12350747e650f5b38451 ;;
        *) echo 'No matching mois-lsp release. Configure a compatible server path.' >&2; exit 1 ;;
    esac
    (
        umask 077
        bin="$HOME/.local/bin"
        mkdir -p "$bin"
        tmp=$(mktemp -d "$bin/.mois-lsp.XXXXXXXX")
        trap 'rm -rf "$tmp"' EXIT
        url="https://github.com/moislang/snova-lsp/releases/download/v1.2.0-beta.1/mois-lsp-$host.tar.gz"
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
