#!/bin/bash
set -Eeuo pipefail
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
[[ $EUID == 0 ]] || exit 1
[[ -r /proc/cmdline ]] || exit 1
if grep -Eq '(^|[[:space:]])(boot=casper|BOOT_IMAGE=/casper/[^[:space:]]+)([[:space:]]|$)' /proc/cmdline; then echo 'Instalação disponível somente no sistema instalado.'; exit 1; fi
export DEBIAN_FRONTEND=noninteractive
case "${1:-}" in
 chrome|remote|fdm|brave)
  if ! command -v curl >/dev/null; then
    apt-get update
    apt-get install -y curl ca-certificates
  fi;;
esac
case "${1:-}" in
 office)
  shopt -s nullglob
  debs=(/usr/share/lunix/office-debs/*.deb)
  (( ${#debs[@]} > 0 )) || { echo 'Pacotes de recuperação do OpenOffice ausentes.'; exit 1; }
  (cd /usr/share/lunix/office-debs; sha256sum -c SHA256SUMS)
  apt-get -o Dpkg::Use-Pty=0 install -y "${debs[@]}"
  test -x /opt/openoffice4/program/soffice
  install -Dm644 /usr/share/lunix/office.desktop /usr/share/applications/lunix-openoffice.desktop;;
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
  [[ $(dpkg-deb -f "$tmp/chrome.deb" Package) == google-chrome-stable ]]
  [[ $(dpkg-deb -f "$tmp/chrome.deb" Architecture) == amd64 ]]
  apt-get update; apt-get install -y "$tmp/chrome.deb";;
 fdm)
  tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
  chmod 755 "$tmp"
  curl -fLSs --retry 3 https://files2.freedownloadmanager.org/6/latest/freedownloadmanager.deb -o "$tmp/fdm.deb"
  printf '%s  %s\n' '5cb172a75d91b48b830b524efeca231579345895fcdf76d57ac6a87308bd0832' "$tmp/fdm.deb" | sha256sum -c -
  [[ $(dpkg-deb -f "$tmp/fdm.deb" Architecture) == amd64 ]]
  apt-get update; apt-get install -y "$tmp/fdm.deb";;
 remote)
  tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
  chmod 755 "$tmp"
  curl -fLSs --retry 3 https://dl.google.com/linux/direct/chrome-remote-desktop_current_amd64.deb -o "$tmp/remote.deb"
  [[ $(dpkg-deb -f "$tmp/remote.deb" Package) == chrome-remote-desktop ]]
  [[ $(dpkg-deb -f "$tmp/remote.deb" Architecture) == amd64 ]]
  apt-get update; apt-get install -y "$tmp/remote.deb";;
 *) exit 2;;
esac
