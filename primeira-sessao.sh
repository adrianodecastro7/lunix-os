#!/usr/bin/env bash
set -eu
[[ ${XDG_CURRENT_DESKTOP:-} == *KDE* ]] || exit 0
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
marker="$cfg/lunix-alpha6-aplicado"
[[ ! -e "$marker" ]] || exit 0
mkdir -p "$cfg"
exec >> "$cfg/lunix-primeira-sessao.log" 2>&1
date -Is
ready=false
for i in $(seq 1 30); do
  if qdbus org.kde.plasmashell /PlasmaShell >/dev/null 2>&1; then ready=true; break; fi
  sleep 1
done
[[ "$ready" == true ]] || exit 1
plasma-apply-colorscheme LunixDark || true
kwriteconfig5 --file kxkbrc --group Layout --key Use true
kwriteconfig5 --file kxkbrc --group Layout --key LayoutList br
if [[ ${XDG_SESSION_TYPE:-} == x11 ]]; then setxkbmap -model abnt2 br || true; fi
plasma-apply-wallpaperimage /usr/share/lunix/wallpaper.jpg || true
if command -v brave-browser >/dev/null; then xdg-settings set default-web-browser brave-browser.desktop || true; fi
if grep -Eq '(^|[[:space:]])(boot=casper|BOOT_IMAGE=/casper/[^[:space:]]+)([[:space:]]|$)' /proc/cmdline; then
  qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat /usr/share/lunix/layout.js)"
fi
kwriteconfig5 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft XIA
kwriteconfig5 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight ""
qdbus org.kde.KWin /KWin reconfigure || true
touch "$marker"
/usr/local/bin/lunix-boas-vindas &
