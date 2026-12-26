#!/bin/sh
# Run on a supported POSIX host. Optionally supply a real pinned tarball.
set -eu
root=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" PATH="$tmp/tools:/usr/bin:/bin"
mkdir "$tmp/tools"
if command -v mois-lsp >/dev/null; then echo "Run without a system-wide server" >&2; exit 1; fi
cat > "$tmp/tools/curl" <<'EOF'
#!/bin/sh
set -eu
while [ "$1" != -o ]; do shift; done
if [ -n "$archive" ]; then cp "$archive" "$2"; else echo invalid > "$2"; fi
EOF
chmod +x "$tmp/tools/curl"
script="$root/vscode/bootstrap/server.sh"
export archive='' MOIS_INSTALL_ONLY=1
if sh "$script" > "$tmp/out" 2>"$tmp/err"; then exit 1; fi
grep -q 'SHA-256 mismatch' "$tmp/err"
test ! -e "$HOME/.local/bin/mois-lsp"
test ! -s "$tmp/out"
if [ "$#" -gt 0 ]; then
    archive=$1
    sh "$script" > "$tmp/out"
    test ! -s "$tmp/out"
    archive=''
    MOIS_INSTALL_ONLY=0 sh "$script" --self-test
fi
echo 'PASS bootstrap'
