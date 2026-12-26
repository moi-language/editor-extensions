#!/bin/sh
set -eu
root=$(CDPATH= cd "$(dirname "$0")" && pwd)
if [ "$#" -eq 0 ]; then exec bash "$root/install_ide.sh"; fi
for editor do
    case "$editor" in
        vscode|jetbrains|zed) sh "$root/install-$editor.sh" ;;
        cursor) VSCODE_CLI=cursor sh "$root/install-vscode.sh" ;;
        *) echo "Usage: sh install.sh [vscode|cursor|jetbrains|zed] ..." >&2; exit 2 ;;
    esac
done
