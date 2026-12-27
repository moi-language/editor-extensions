#!/bin/sh
# stdout belongs to the LSP connection, including on the first launch.
set -eu
server=$(command -v mois-lsp || :)
if [ -z "$server" ]; then server="$HOME/.local/bin/mois-lsp"; fi
if [ ! -x "$server" ]; then
    case "$(uname -s)-$(uname -m)" in
        Linux-x86_64|Linux-amd64) host=linux-x86_64; sha=b94cdcfe6458f89964f944b3c0f1dbe4ee06b76754e9aa4a655ee883d6c1b17a ;;
        Linux-arm64|Linux-aarch64) host=linux-aarch64; sha=389c651e1b61947fcb5b8e76395c6049709cea547df242bf2f28646625ba61f8 ;;
        Darwin-arm64|Darwin-aarch64) host=darwin-aarch64; sha=540fea52983f0b99092433bbb30a6f43a25cea6d4bb447f350fdc032af4086c6 ;;
        *) echo 'No matching mois-lsp release. Configure a compatible server path.' >&2; exit 1 ;;
    esac
    (
        umask 077
        bin="$HOME/.local/bin"
        mkdir -p "$bin"
        tmp=$(mktemp -d "$bin/.mois-lsp.XXXXXXXX")
        trap 'rm -rf "$tmp"' EXIT
        url="https://github.com/moislang/moi-lsp/releases/download/v1.2.1/mois-lsp-$host.tar.gz"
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
