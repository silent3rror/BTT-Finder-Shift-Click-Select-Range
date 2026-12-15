#!/usr/bin/env bash
# Finder Shift-Click Range: uninstaller. Removes the helper and the BTT trigger.
# Leaves Homebrew, BetterTouchTool and the Xcode tools installed.
set -euo pipefail

PRESET_NAME="Finder Range Select"
BIN="$HOME/Library/Scripts/finder-range-select"

if [[ -d /Applications/BetterTouchTool.app ]] && pgrep -x BetterTouchTool >/dev/null; then
  uuids="$(osascript -e "tell application \"BetterTouchTool\" to get_triggers preset \"$PRESET_NAME\"" 2>/dev/null \
    | /usr/bin/python3 -c 'import json,sys
try: d=json.load(sys.stdin)
except Exception: d=[]
print("\n".join(t["BTTUUID"] for t in d if t.get("BTTTriggerType")==1000))' || true)"
  for u in $uuids; do
    osascript -e "tell application \"BetterTouchTool\" to delete_trigger \"$u\"" >/dev/null
    echo "Removed BTT trigger $u"
  done
  echo "You can delete the now-empty \"$PRESET_NAME\" preset in BetterTouchTool's preset list."
else
  echo "BetterTouchTool isn't running; open it and run this again to remove the trigger."
fi

rm -f "$BIN" && echo "Removed $BIN"
