#!/usr/bin/env bash
set -eu
[[ ${XDG_CURRENT_DESKTOP:-} == *KDE* ]] || exit 0
marker="${XDG_CONFIG_HOME:-$HOME/.config}/lunix-alpha1-aplicado"
[[ ! -e "$marker" ]] || exit 0
mkdir -p "$(dirname "$marker")"
if command -v plasma-apply-colorscheme >/dev/null; then
  plasma-apply-colorscheme LunixDark
fi
if [[ -f /usr/share/lunix/wallpaper.jpg ]]; then
  plasma-apply-wallpaperimage /usr/share/lunix/wallpaper.jpg
fi
touch "$marker"
