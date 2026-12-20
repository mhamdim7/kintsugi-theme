# Kintsugi

A complete GNOME theme built around *kintsugi*, the Japanese art of mending
broken pottery with gold. The dark look is raku-black glaze (true black where it
helps an OLED panel) with gold seams. The light look is warm porcelain with the
same gold.

![The dark and light wallpapers](docs/wallpapers.jpg)

![Folder icons on dark and light backgrounds](docs/folders.png)

| | Dark (`Kintsugi`) | Light (`Kintsugi-Light`) |
|---|---|---|
| Top bar | black, with a faint gold seam along its edge | the same black rim |
| Quick settings | ink panel, gold-leaf toggles with a soft glow | porcelain panel, gold-leaf toggles |
| Apps (GTK 4 and GTK 3) | ink surfaces, gold accent, gold seam on selected sidebar rows | porcelain surfaces, deeper gold |
| Wallpaper | glaze with three gold fractures, glowing | porcelain with gold seams |

It also covers menus, the calendar and notifications, dialogs, the volume and
brightness popups, Alt+Tab, the overview and app grid, scrollbars and the
folder icons. Each folder has its own mended crack. If you use the Magnify Dock
extension, the dock gets a gold rim too.

Fonts are not touched.

Tested on Fedora 45 with GNOME 51.

## Install

```bash
./install.sh
```

No sudo needed: everything goes into your home folder. The top bar needs the
*User Themes* extension (`gnome-shell-extension-user-theme` on Fedora).

The installer sets the GTK theme, shell theme, icons, cursor (Adwaita), accent
color (yellow) and wallpaper. It saves your previous settings first.

Switching Dark Style in Settings or Quick Settings swaps the whole desktop
between the two looks. GTK 4 apps follow by themselves; a small user service
(`kintsugi-follow`) switches GTK 3 apps and the top bar.

## Remove

```bash
./uninstall.sh
```

This puts back the theme, icons, cursor, accent color and wallpaper you had
before the first install.

## Rebuild

```bash
python3 build.py && ./install.sh
```

Needs Python 3, PyGObject and Pillow. The shell theme is made from your
installed GNOME's own stylesheet, so rebuild after a GNOME upgrade. The colors
live in `src/palette.py`, and the hand-written styling in `src/*.css`.

## Flatpak apps

Flatpak apps don't read your home folder's themes by default. To theme them
too:

```bash
flatpak override --user --filesystem=xdg-config/gtk-4.0:ro --filesystem=xdg-data/themes:ro
```

## Known GNOME issue: a stall when switching Dark Style

User Themes 51.0 as shipped in Fedora 45 leaks a settings listener every time
the screen locks and unlocks. Each theme switch then reloads the shell
stylesheet once per leaked listener, so switches get slower the longer you stay
logged in.

You're affected if `disable()` in
`/usr/share/gnome-shell/extensions/user-theme@gnome-shell-extensions.gcampax.github.com/extension.js`
calls `this._settings?.disconnectObject()` with empty parentheses. To fix it,
put a corrected copy in your home folder, which GNOME loads instead:

```bash
cp -r /usr/share/gnome-shell/extensions/user-theme@gnome-shell-extensions.gcampax.github.com ~/.local/share/gnome-shell/extensions/
```

```bash
sed -i 's/disconnectObject();/disconnectObject(this);/' ~/.local/share/gnome-shell/extensions/user-theme@gnome-shell-extensions.gcampax.github.com/extension.js
```

Then log out and back in. Delete the copy once your distribution ships a fixed
version, because it also shadows future updates.

## License

MIT for this repository's own files; see [LICENSE](LICENSE).

The GTK 3 layer is built on [adw-gtk3](https://github.com/lassekongo83/adw-gtk3)
6.5 (LGPL-2.1), vendored in `vendor/adw-gtk3` with its license. The built shell
theme includes GNOME Shell's own stylesheet (GPL-2.0-or-later), read from your
system at build time.
