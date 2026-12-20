#!/usr/bin/env bash
# Install and apply the Kintsugi theme for the current user (no sudo).
# Run ./uninstall.sh to go back to exactly what you had before.
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
BUILD="$HERE/build"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE="$DATA/kintsugi"
IFACE=org.gnome.desktop.interface
UT=org.gnome.shell.extensions.user-theme
UT_UUID=user-theme@gnome-shell-extensions.gcampax.github.com

[ -d "$BUILD/themes" ] || python3 "$HERE/build.py"

have_user_theme() { gsettings list-keys "$UT" >/dev/null 2>&1; }

# ---- remember what was set before, once, so uninstall can restore it
mkdir -p "$STATE"
if [ ! -f "$STATE/restore.sh" ]; then
  {
    echo "# Written by Kintsugi's install.sh: the settings from before it was installed."
    for k in gtk-theme icon-theme cursor-theme accent-color; do
      echo "gsettings set $IFACE $k $(printf %q "$(gsettings get $IFACE $k)")"
    done
    for k in picture-uri picture-uri-dark; do
      echo "gsettings set org.gnome.desktop.background $k $(printf %q "$(gsettings get org.gnome.desktop.background $k)")"
    done
    echo "gsettings set org.gnome.desktop.screensaver picture-uri $(printf %q "$(gsettings get org.gnome.desktop.screensaver picture-uri)")"
    if have_user_theme; then
      echo "gsettings set $UT name $(printf %q "$(gsettings get $UT name)")"
    fi
  } > "$STATE/restore.sh"
  # GTK 4 user stylesheet and links, and the GTK 3 settings file
  mkdir -p "$STATE/gtk-4.0" "$STATE/gtk-3.0"
  for f in gtk.css gtk-dark.css assets; do
    [ -e "$CONF/gtk-4.0/$f" ] || [ -L "$CONF/gtk-4.0/$f" ] || continue
    cp -P -r "$CONF/gtk-4.0/$f" "$STATE/gtk-4.0/$f"
  done
  [ -f "$CONF/gtk-3.0/settings.ini" ] && cp "$CONF/gtk-3.0/settings.ini" "$STATE/gtk-3.0/settings.ini"
  echo "saved your current look in $STATE"
fi

# ---- files
mkdir -p "$DATA/themes" "$DATA/icons" "$DATA/backgrounds/kintsugi" "$DATA/gnome-background-properties"
for t in Kintsugi Kintsugi-Light; do
  rm -rf "${DATA:?}/themes/$t"
  cp -r "$BUILD/themes/$t" "$DATA/themes/$t"
done
cp "$BUILD/themes/ADW-GTK3-LICENSE" "$DATA/themes/Kintsugi/ADW-GTK3-LICENSE"
rm -rf "${DATA:?}/icons/Kintsugi"
cp -r "$BUILD/icons/Kintsugi" "$DATA/icons/Kintsugi"
gtk-update-icon-cache -q -t -f "$DATA/icons/Kintsugi" 2>/dev/null || true
cp "$BUILD/backgrounds/"*.jpg "$DATA/backgrounds/kintsugi/"

cat > "$DATA/gnome-background-properties/kintsugi.xml" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE wallpapers SYSTEM "gnome-wp-list.dtd">
<wallpapers>
  <wallpaper deleted="false">
    <name>Kintsugi</name>
    <filename>$DATA/backgrounds/kintsugi/kintsugi-light.jpg</filename>
    <filename-dark>$DATA/backgrounds/kintsugi/kintsugi-dark.jpg</filename-dark>
    <options>zoom</options>
    <shade_type>solid</shade_type>
    <pcolor>#0A0B10</pcolor>
    <scolor>#0A0B10</scolor>
  </wallpaper>
</wallpapers>
EOF

# ---- GTK 4 / libadwaita apps read ~/.config/gtk-4.0/gtk.css
mkdir -p "$CONF/gtk-4.0"
for f in gtk.css gtk-dark.css; do
  rm -f "${CONF:?}/gtk-4.0/$f"
  ln -s "$DATA/themes/Kintsugi/libadwaita/gtk.css" "$CONF/gtk-4.0/$f"
done
# A previous theme's asset link would be left pointing at nothing useful.
if [ -L "$CONF/gtk-4.0/assets" ]; then rm -f "${CONF:?}/gtk-4.0/assets"; fi

# ---- GTK 3: let the theme, not a forced setting, decide dark or light
if [ -f "$CONF/gtk-3.0/settings.ini" ]; then
  sed -i '/^gtk-application-prefer-dark-theme=/d' "$CONF/gtk-3.0/settings.ini"
fi

# ---- the follow helper (switches GTK 3 + shell with GNOME's Dark Style)
mkdir -p "$HOME/.local/bin" "$CONF/systemd/user"
install -m 755 "$BUILD/kintsugi-follow" "$HOME/.local/bin/kintsugi-follow"
install -m 644 "$BUILD/kintsugi-follow.service" "$CONF/systemd/user/kintsugi-follow.service"

# ---- apply
if [ "$(gsettings get $IFACE color-scheme)" = "'prefer-dark'" ]; then THEME=Kintsugi; else THEME=Kintsugi-Light; fi
gsettings set $IFACE gtk-theme "$THEME"
gsettings set $IFACE icon-theme Kintsugi
gsettings set $IFACE cursor-theme Adwaita
gsettings set $IFACE accent-color yellow
gsettings set org.gnome.desktop.background picture-uri "file://$DATA/backgrounds/kintsugi/kintsugi-light.jpg"
gsettings set org.gnome.desktop.background picture-uri-dark "file://$DATA/backgrounds/kintsugi/kintsugi-dark.jpg"
gsettings set org.gnome.desktop.screensaver picture-uri "file://$DATA/backgrounds/kintsugi/kintsugi-dark.jpg"

if have_user_theme; then
  # Re-setting the name makes the shell reload the stylesheet straight away.
  gsettings set $UT name ''
  gsettings set $UT name "$THEME"
  gnome-extensions enable "$UT_UUID" 2>/dev/null || true
else
  echo "note: the top bar needs the User Themes extension:"
  echo "      sudo dnf install gnome-shell-extension-user-theme   (then log out and back in, and run this again)"
fi

systemctl --user daemon-reload
systemctl --user enable --now kintsugi-follow.service >/dev/null 2>&1 || \
  echo "note: could not start kintsugi-follow; GTK 3 apps won't switch with Dark Style until it runs"

echo "Kintsugi applied ($THEME). Open apps pick it up when restarted."
