#!/usr/bin/env bash
set -eu
[[ ${XDG_CURRENT_DESKTOP:-} == *KDE* ]] || exit 0
marker="${XDG_CONFIG_HOME:-$HOME/.config}/lunix-alpha4-aplicado"
[[ ! -e "$marker" ]] || exit 0
mkdir -p "$(dirname "$marker")"
# Give Plasma time to initialize before applying the layout.
for i in $(seq 1 30); do
  qdbus org.kde.plasmashell /PlasmaShell >/dev/null 2>&1 && break
  sleep 1
done
plasma-apply-colorscheme LunixDark
kwriteconfig5 --file kxkbrc --group Layout --key Use true
kwriteconfig5 --file kxkbrc --group Layout --key LayoutList br
if [[ ${XDG_SESSION_TYPE:-} == x11 ]]; then setxkbmap br || true; fi
if [[ -f /usr/share/lunix/wallpaper.jpg ]]; then
  plasma-apply-wallpaperimage /usr/share/lunix/wallpaper.jpg
fi
# Only in live session: never replace panels of an existing installed user.
if grep -Eq '(^|[[:space:]])(boot=casper|BOOT_IMAGE=/casper/[^[:space:]]+)([[:space:]]|$)' /proc/cmdline; then
  qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat /usr/share/lunix/layout.js)"
fi
kwriteconfig5 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft XIA
kwriteconfig5 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight ""
qdbus org.kde.KWin /KWin reconfigure || true
touch "$marker"
