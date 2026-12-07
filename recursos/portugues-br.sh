#!/usr/bin/env bash
set -Eeuo pipefail
r=$(realpath "$1")
[[ "$r" != / && -d "$r/usr/share/plasma" ]]
# Temporary DNS and service policy for offline-image package installation.
tmp=$(mktemp -d)
restore() {
  rm -f "$r/etc/resolv.conf" "$r/usr/sbin/policy-rc.d"
  for f in resolv.conf policy-rc.d; do
    if [[ -e "$tmp/$f" || -L "$tmp/$f" ]]; then
      if [[ "$f" == resolv.conf ]]; then mv "$tmp/$f" "$r/etc/$f"; else mv "$tmp/$f" "$r/usr/sbin/$f"; fi
    fi
  done
  rm -rf "$tmp"
}
if [[ -e "$r/etc/resolv.conf" || -L "$r/etc/resolv.conf" ]]; then cp -a "$r/etc/resolv.conf" "$tmp/"; fi
if [[ -e "$r/usr/sbin/policy-rc.d" || -L "$r/usr/sbin/policy-rc.d" ]]; then cp -a "$r/usr/sbin/policy-rc.d" "$tmp/"; fi
trap restore EXIT
rm -f "$r/etc/resolv.conf" "$r/usr/sbin/policy-rc.d"
cp -L /etc/resolv.conf "$r/etc/resolv.conf"
printf '#!/bin/sh\nexit 101\n' > "$r/usr/sbin/policy-rc.d"
chmod 755 "$r/usr/sbin/policy-rc.d"
chroot "$r" apt-get update
chroot "$r" env DEBIAN_FRONTEND=noninteractive apt-get -o Dpkg::Use-Pty=0 install -y --no-install-recommends language-pack-pt language-pack-kde-pt language-pack-gnome-pt python3-pyqt5 python3-gi
# Install approved Ubuntu-native applications into the image itself.
chroot "$r" env DEBIAN_FRONTEND=noninteractive apt-get -o Dpkg::Use-Pty=0 install -y --no-install-recommends vlc elisa okular gwenview dolphin ark kate kcalc kde-spectacle timeshift plasma-discover konsole plasma-systemmonitor flatpak
chroot "$r" dpkg-query -W vlc elisa okular gwenview dolphin ark kate kcalc kde-spectacle timeshift plasma-discover konsole plasma-systemmonitor
# Brave: official signed repository, no unsigned packages.
install -d "$r/usr/share/keyrings" "$r/etc/apt/sources.list.d"
curl -fLSs --retry 3 https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg -o "$r/usr/share/keyrings/brave-browser-archive-keyring.gpg"
chmod 644 "$r/usr/share/keyrings/brave-browser-archive-keyring.gpg"
printf '%s\n' 'deb [signed-by=/usr/share/keyrings/brave-browser-archive-keyring.gpg arch=amd64] https://brave-browser-apt-release.s3.brave.com/ stable main' > "$r/etc/apt/sources.list.d/brave-browser-release.list"
chroot "$r" apt-get update
chroot "$r" env DEBIAN_FRONTEND=noninteractive apt-get -o Dpkg::Use-Pty=0 install -y brave-browser
chroot "$r" dpkg-query -W brave-browser
chroot "$r" apt-get clean
install -d "$r/etc/default" "$r/etc/skel/.config"
printf 'LANG=pt_BR.UTF-8\nLANGUAGE=pt_BR:pt\n' > "$r/etc/default/locale"
printf 'XKBMODEL="abnt2"\nXKBLAYOUT="br"\nXKBVARIANT=""\nXKBOPTIONS=""\n' > "$r/etc/default/keyboard"
printf '[Translations]\nLANGUAGE=pt_BR:pt\n[Formats]\nLANG=pt_BR.UTF-8\n' > "$r/etc/skel/.config/plasma-localerc"
printf '[Layout]\nUse=true\nLayoutList=br\nModel=abnt2\n' > "$r/etc/skel/.config/kxkbrc"
chroot "$r" locale-gen pt_BR.UTF-8
chroot "$r" locale -a | grep -Eiq '^pt_BR\.(utf8|UTF-8)$'
if [[ -f "$r/usr/share/zoneinfo/America/Sao_Paulo" ]]; then
  ln -sfn /usr/share/zoneinfo/America/Sao_Paulo "$r/etc/localtime"
  printf 'America/Sao_Paulo\n' > "$r/etc/timezone"
fi
chroot "$r" dpkg-query -W language-pack-pt language-pack-kde-pt language-pack-gnome-pt
find "$r/usr/share/locale/pt_BR" -name '*.mo' -print | sed -n '1,30p'
