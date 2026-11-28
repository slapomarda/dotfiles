#!/usr/bin/env bash
set -u

URL="${1:-}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE_DIR="$SCRIPT_DIR/firefox-typst-preview"
PROFILE="$HOME/.local/share/firefox-typst-preview"

[ -n "$URL" ] || exit 1

if [ -d "$TEMPLATE_DIR" ]; then
  mkdir -p "$PROFILE/chrome"
  [ -f "$PROFILE/user.js" ] || cp "$TEMPLATE_DIR/user.js" "$PROFILE/user.js"
  [ -f "$PROFILE/chrome/userChrome.css" ] || cp "$TEMPLATE_DIR/chrome/userChrome.css" "$PROFILE/chrome/userChrome.css"
fi

if command -v hyprctl >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then
  WS=$(hyprctl activeworkspace -j 2>/dev/null | jq -r '.id // empty')
  BEFORE=$(hyprctl clients -j 2>/dev/null | jq -r --arg ws "$WS" \
    '[.[] | select((.workspace.id | tostring) == $ws and .class == "firefox") | .address] | join(" ")')

  # Force next split to the right of Neovim (Hyprland 0.57.2 Lua dispatcher syntax)
  hyprctl dispatch 'hl.dsp.layout("preselect r")' >/dev/null 2>&1

  # Launch clean detached Firefox window
  firefox --profile "$PROFILE" --class typst-preview --new-window "$URL" >/dev/null 2>&1 &

  # Wait up to 6s for the new Firefox window on this workspace, then set 2/5 left (Neovim) / 3/5 right (Firefox)
  for _ in $(seq 1 60); do
    NEW_ADDR=$(hyprctl clients -j 2>/dev/null | jq -r --arg ws "$WS" --arg before " $BEFORE " \
      '.[] | select((.workspace.id | tostring) == $ws and .class == "firefox") | .address as $addr | select(($before | contains(" " + $addr + " ")) | not) | $addr' \
      | head -n 1)
    if [ -n "$NEW_ADDR" ]; then
      sleep 0.08
      hyprctl dispatch 'hl.dsp.layout("splitratio 0.80 exact")' >/dev/null 2>&1
      hyprctl dispatch 'hl.dsp.focus({ direction = "l" })' >/dev/null 2>&1
      break
    fi
    sleep 0.1
  done
else
  firefox --profile "$PROFILE" --class typst-preview --new-window "$URL" >/dev/null 2>&1 &
fi
