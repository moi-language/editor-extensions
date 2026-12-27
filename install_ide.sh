#!/usr/bin/env bash
# install_ide.sh - Interactive IDE setup script
# This script presents a checklist UI for selecting an IDE.
# Uses dialog when available.

set -eu
if ! command -v dialog >/dev/null; then
  echo 'Choose editors separated by spaces (vscode cursor jetbrains zed)' >&2
  read -r -a editors
  if (( ${#editors[@]} == 0 )); then exit 0; fi
  exec sh "$(dirname "$0")/install.sh" "${editors[@]}"
fi

OPTIONS=(
  "vscode" "Visual Studio Code" off
  "zed" "Zed" off
  "jetbrains" "JetBrains IDEs" off
)

TMPFILE=$(mktemp)

dialog --clear \
  --title "Choose a setup for your IDE" \
  --checklist "\n-- Toggle options using Space --\n-- Submit on Enter --" \
  16 50 3 \
  "${OPTIONS[@]}" 2> "$TMPFILE" || { rm -f "$TMPFILE"; exit 0; }

SELECTION=$(cat "$TMPFILE")
rm -f "$TMPFILE"

if [[ -z $SELECTION ]]; then
  echo "No option selected. Exiting."
  exit 0
fi

print_status() {
  local tag=$1
  local label=$2
  if [[ $SELECTION == *"$tag"* ]]; then
    echo "(x) $label"
  else
    echo "( ) $label"
  fi
}

echo "You selected:"
print_status "vscode" "Visual Studio Code"
print_status "zed" "Zed"
print_status "jetbrains" "JetBrains IDEs"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ $SELECTION == *"vscode"* ]]; then
  echo "Installing Snovalang extension for VS Code..."
  "$SCRIPT_DIR/install-vscode.sh"
fi
if [[ $SELECTION == *"zed"* ]]; then
  echo "Installing Snovalang extension for Zed..."
  "$SCRIPT_DIR/install-zed.sh"
fi
if [[ $SELECTION == *"jetbrains"* ]]; then
  echo "Installing Snovalang plugin for JetBrains IDEs..."
  "$SCRIPT_DIR/install-jetbrains.sh"
fi

exit 0
