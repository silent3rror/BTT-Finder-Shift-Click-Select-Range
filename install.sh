#!/usr/bin/env bash
# Finder Shift-Click Range: installer.
# Installs prerequisites (Xcode Command Line Tools, Homebrew, BetterTouchTool), builds the
# helper, and loads the BetterTouchTool preset. Safe to run again.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$HOME/Library/Scripts"
BIN="$BIN_DIR/finder-range-select"
PRESET_NAME="Finder Range Select"
PRESET_FILE="$REPO_DIR/btt/finder-range-select.bttpreset"
BTT_APP="/Applications/BetterTouchTool.app"

step() { printf '\n\033[1;34m==>\033[0m \033[1m%s\033[0m\n' "$*"; }
note() { printf '    %s\n' "$*"; }
die()  { printf '\n\033[1;31mError:\033[0m %s\n' "$*" >&2; exit 1; }

[[ "$(uname -s)" == "Darwin" ]] || die "This only works on macOS."

# 1. Xcode Command Line Tools (provides swiftc)
step "Checking Xcode Command Line Tools"
if ! xcode-select -p >/dev/null 2>&1 || ! command -v swiftc >/dev/null 2>&1; then
  note "Not found. Starting the installer: follow the macOS dialog, then run ./install.sh again."
  xcode-select --install || true
  exit 1
fi
note "OK ($(swiftc --version 2>&1 | head -1))"

# 2. Homebrew
step "Checking Homebrew"
if ! command -v brew >/dev/null 2>&1; then
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do [[ -x "$b" ]] && eval "$("$b" shellenv)"; done
fi
if ! command -v brew >/dev/null 2>&1; then
  note "Not found. Installing Homebrew (it will ask for your password)."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do [[ -x "$b" ]] && eval "$("$b" shellenv)"; done
  command -v brew >/dev/null 2>&1 || die "Homebrew install did not finish. Install it from https://brew.sh and run this again."
fi
note "OK ($(brew --version | head -1))"

# 3. BetterTouchTool
step "Checking BetterTouchTool"
if [[ ! -d "$BTT_APP" ]]; then
  note "Not found. Installing with Homebrew."
  brew install --cask bettertouchtool
fi
note "OK ($(defaults read "$BTT_APP/Contents/Info" CFBundleShortVersionString 2>/dev/null || echo installed))"

# 4. Build the helper
step "Building the helper"
mkdir -p "$BIN_DIR"
swiftc -O "$REPO_DIR/src/finder-range-select.swift" -o "$BIN"
note "Installed $BIN"

# 5. Load the BTT preset
step "Loading the BetterTouchTool preset"
open -a BetterTouchTool
for _ in $(seq 1 30); do
  osascript -e 'tell application "BetterTouchTool" to get_triggers' >/dev/null 2>&1 && break
  sleep 1
done
existing="$(osascript -e "tell application \"BetterTouchTool\" to get_triggers preset \"$PRESET_NAME\"" 2>/dev/null || true)"
if printf '%s' "$existing" | grep -q 'finder-range-select'; then
  note "Preset \"$PRESET_NAME\" is already loaded; leaving it as is."
else
  note "BetterTouchTool will ask you to confirm the import: click Import."
  osascript -e "tell application \"BetterTouchTool\" to import_preset \"$PRESET_FILE\"" >/dev/null
  loaded=""
  for _ in $(seq 1 120); do
    if osascript -e "tell application \"BetterTouchTool\" to get_triggers preset \"$PRESET_NAME\"" 2>/dev/null \
         | grep -q 'finder-range-select'; then loaded=1; break; fi
    sleep 1
  done
  [[ -n "$loaded" ]] || die "The preset wasn't imported. Confirm BetterTouchTool's import dialog, then run ./install.sh again."
  note "Imported preset \"$PRESET_NAME\" (a Shift + Left Click trigger for Finder)."
fi

step "Done"
cat <<'EOF'
    One manual step, if you haven't done it already:
      System Settings > Privacy & Security > Accessibility > turn on BetterTouchTool.
    The first time it runs, macOS may also ask whether BetterTouchTool may control
    BetterTouchTool (used to pass Shift-clicks through in List and Column view): click Allow.

    Try it: in a Finder window in Icon view, click one file, then Shift-click another.
EOF
