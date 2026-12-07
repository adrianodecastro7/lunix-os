#!/bin/bash
set -Eeuo pipefail
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
[[ $EUID == 0 ]] || exit 1
if grep -Eq '(^|[[:space:]])(boot=casper|BOOT_IMAGE=/casper/[^[:space:]]+)([[:space:]]|$)' /proc/cmdline; then echo 'Instalação disponível somente no sistema instalado.'; exit 1; fi
export DEBIAN_FRONTEND=noninteractive
case "${1:-}" in
 essenciais) apt-get update; apt-get -o Dpkg::Use-Pty=0 install -y --no-install-recommends vlc elisa okular gwenview dolphin ark kate kcalc kde-spectacle timeshift plasma-discover konsole plasma-systemmonitor flatpak;;
 brave)
  tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
  curl -fLSs https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg -o "$tmp/brave.gpg"
  install -m 644 "$tmp/brave.gpg" /usr/share/keyrings/brave-browser-archive-keyring.gpg
  printf '%s\n' 'deb [signed-by=/usr/share/keyrings/brave-browser-archive-keyring.gpg arch=amd64] https://brave-browser-apt-release.s3.brave.com/ stable main' > /etc/apt/sources.list.d/brave-browser-release.list
  apt-get update; apt-get install -y brave-browser;;
 chrome)
  tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
  chmod 755 "$tmp"
  curl -fLSs https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb -o "$tmp/chrome.deb"
  apt-get update; apt-get install -y "$tmp/chrome.deb";;
 *) exit 2;;
esac
