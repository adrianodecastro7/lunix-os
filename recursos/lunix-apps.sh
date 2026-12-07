#!/bin/bash
set -euo pipefail
if grep -qw boot=casper /proc/cmdline; then echo 'Instale o sistema antes de instalar aplicativos complementares.'; exit 1; fi
echo 'Este assistente instala programas dos repositórios Ubuntu e, opcionalmente, Brave.'
read -r -p 'Continuar? [s/N] ' answer
[[ "$answer" =~ ^[sS]$ ]] || exit 0
sudo apt-get update
sudo apt-get install --no-install-recommends vlc elisa okular gwenview dolphin ark kate kcalc kde-spectacle timeshift plasma-discover konsole plasma-systemmonitor flatpak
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

read -r -p 'Instalar Google Chrome pelo pacote oficial? [s/N] ' answer
if [[ "$answer" =~ ^[sS]$ ]]; then
  d=$(mktemp -d)
  curl -fLSs https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb -o "$d/chrome.deb"
  chmod 755 "$d"
  sudo apt-get install "$d/chrome.deb"
  rm -rf "$d"
fi
read -r -p 'Instalar LocalSend via Flathub? [s/N] ' answer
if [[ "$answer" =~ ^[sS]$ ]]; then
  flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
  flatpak install --user flathub org.localsend.localsend_app
fi
read -r -p 'Criar atalho WhatsApp Web? [s/N] ' answer
if [[ "$answer" =~ ^[sS]$ ]]; then
  mkdir -p "$HOME/.local/share/applications"
  cat > "$HOME/.local/share/applications/lunix-whatsapp.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=WhatsApp
Exec=xdg-open https://web.whatsapp.com/
Icon=internet-chat
Categories=Network;InstantMessaging;
Terminal=false
EOF
fi
echo 'Para os demais aplicativos, abra o catálogo de fontes oficiais no menu Lunix.'
