#!/bin/bash
set -euo pipefail
if grep -qw boot=casper /proc/cmdline; then echo 'Instale o sistema antes de instalar aplicativos complementares.'; exit 1; fi
echo 'Este assistente instala programas dos repositórios Ubuntu e, opcionalmente, Brave.'
read -r -p 'Continuar? [s/N] ' answer
[[ "$answer" =~ ^[sS]$ ]] || exit 0
sudo apt-get update
sudo apt-get install --no-install-recommends vlc elisa okular gwenview dolphin ark kate kcalc spectacle timeshift plasma-discover konsole plasma-systemmonitor flatpak
read -r -p 'Instalar Brave pelo repositório oficial? [s/N] ' answer
if [[ "$answer" =~ ^[sS]$ ]]; then
  tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
  curl -fLSs https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg -o "$tmp/brave.gpg"
  sudo install -m 644 "$tmp/brave.gpg" /usr/share/keyrings/brave-browser-archive-keyring.gpg
  printf '%s\n' 'deb [signed-by=/usr/share/keyrings/brave-browser-archive-keyring.gpg arch=amd64] https://brave-browser-apt-release.s3.brave.com/ stable main' | sudo tee /etc/apt/sources.list.d/brave-browser-release.list >/dev/null
  sudo apt-get update
  sudo apt-get install brave-browser
  xdg-settings set default-web-browser brave-browser.desktop
fi
echo 'Concluído. Consulte o catálogo Lunix para os demais aplicativos.'
