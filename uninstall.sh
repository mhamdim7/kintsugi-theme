#!/usr/bin/env bash
# Remove the Kintsugi theme and restore the look saved by install.sh.
set -euo pipefail

DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE="$DATA/kintsugi"

systemctl --user disable --now kintsugi-follow.service >/dev/null 2>&1 || true
rm -f "${CONF:?}/systemd/user/kintsugi-follow.service" "$HOME/.local/bin/kintsugi-follow"
systemctl --user daemon-reload || true

# GTK 4: drop our links, put back whatever was there
for f in gtk.css gtk-dark.css; do
  case "$(readlink "$CONF/gtk-4.0/$f" 2>/dev/null || true)" in
    */themes/Kintsugi/*) rm -f "${CONF:?}/gtk-4.0/$f" ;;
  esac
done
if [ -d "$STATE/gtk-4.0" ]; then
  for f in gtk.css gtk-dark.css assets; do
    if [ -e "$STATE/gtk-4.0/$f" ] || [ -L "$STATE/gtk-4.0/$f" ]; then
      if [ ! -e "$CONF/gtk-4.0/$f" ] && [ ! -L "$CONF/gtk-4.0/$f" ]; then
        cp -P -r "$STATE/gtk-4.0/$f" "$CONF/gtk-4.0/$f"
      fi
    fi
  done
fi
if [ -f "$STATE/gtk-3.0/settings.ini" ]; then
  cp "$STATE/gtk-3.0/settings.ini" "$CONF/gtk-3.0/settings.ini"
fi

if [ -f "$STATE/restore.sh" ]; then
  bash "$STATE/restore.sh"
  echo "restored your previous settings"
fi

rm -rf "${DATA:?}/themes/Kintsugi" "${DATA:?}/themes/Kintsugi-Light" "${DATA:?}/icons/Kintsugi" \
       "${DATA:?}/backgrounds/kintsugi" "${STATE:?}"
rm -f "${DATA:?}/gnome-background-properties/kintsugi.xml"
echo "Kintsugi removed."
