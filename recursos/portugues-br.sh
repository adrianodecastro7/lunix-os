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
chroot "$r" env DEBIAN_FRONTEND=noninteractive apt-get -o Dpkg::Use-Pty=0 install -y --no-install-recommends language-pack-pt language-pack-kde-pt language-pack-gnome-pt python3-pyqt5 python3-gi curl ca-certificates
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
# Native third-party packages, pinned to upstream release and SHA256.
install -d -m 755 "$r/tmp/lunix-debs"
install_native() {
  local name="$1" url="$2" sha="$3" dest="/tmp/lunix-debs/$1.deb"
  curl -fLSs --retry 3 "$url" -o "$r$dest"
  printf '%s  %s\n' "$sha" "$r$dest" | sha256sum -c -
  [[ $(dpkg-deb -f "$r$dest" Architecture) == amd64 ]]
  local pkg
  pkg=$(dpkg-deb -f "$r$dest" Package)
  chroot "$r" env DEBIAN_FRONTEND=noninteractive apt-get -o Dpkg::Use-Pty=0 install -y --no-install-recommends "$dest"
  chroot "$r" dpkg-query -W "$pkg"
  rm -f "$r$dest"
}
install_native localsend https://github.com/localsend/localsend/releases/download/v1.19.0/LocalSend-1.19.0-linux-x86-64.deb f2cc2d1f8a2542799576e4c1cc61ed1f35c6a7dba2f375870e8500eab6fbfe66
install_native artcraft-launcher https://github.com/storytold/craft-launcher/releases/download/v0.20.7/artcraft-launcher-0.20.7-linux-x86_64.deb 091587854c1bf354e79a5fcb2c6b2426451d3e61d8f9522a05e1ed481d20268f
install_native exifcleaner https://github.com/szTheory/exifcleaner/releases/download/v4.8.0/exifcleaner_4.8.0_amd64.deb d6d29e9c340c60535edadfae45f08deeb931b192d5c5a14bb9a4b679c76acd72
rmdir "$r/tmp/lunix-debs"
# Apache OpenOffice: upstream pt-BR distribution, retain bundled license notices.
aoo=Apache_OpenOffice_4.1.17_Linux_x86-64_install-deb_pt-BR.tar.gz
aoo_url=https://downloads.apache.org/openoffice/4.1.17/binaries/pt-BR
install -d -m 755 "$r/tmp/lunix-office"
curl -fLSs --retry 3 "$aoo_url/$aoo" -o "$r/tmp/lunix-office/$aoo"
curl -fLSs --retry 3 "$aoo_url/$aoo.sha256" -o "$r/tmp/lunix-office/$aoo.sha256"
(cd "$r/tmp/lunix-office"; sha256sum -c "$aoo.sha256"; tar -xzf "$aoo")
mapfile -t office_debs < <(find "$r/tmp/lunix-office" -type f -name '*.deb' ! -path '*/desktop-integration/*' | sort)
[[ ${#office_debs[@]} -gt 0 ]]
office_args=()
for deb in "${office_debs[@]}"; do office_args+=("${deb#"$r"}"); done
# Keep LibreOffice and its existing desktop integration intact.
chroot "$r" env DEBIAN_FRONTEND=noninteractive apt-get -o Dpkg::Use-Pty=0 install -y --no-install-recommends "${office_args[@]}"
test -x "$r/opt/openoffice4/program/soffice"
install -d "$r/usr/share/applications"
cat > "$r/usr/share/applications/lunix-openoffice.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Apache OpenOffice
Exec=/opt/openoffice4/program/soffice %U
Icon=/usr/share/pixmaps/lunix-openoffice.png
Terminal=false
Categories=Office;
EOF
icon=$(find "$r/opt/openoffice4" -type f -iname "*mainapp*.png" | sort | tail -1)
if [[ -n "$icon" ]]; then install -Dm644 "$icon" "$r/usr/share/pixmaps/lunix-openoffice.png"; else sed -i "s|^Icon=.*|Icon=libreoffice-startcenter|" "$r/usr/share/applications/lunix-openoffice.desktop"; fi
# Preserve explicit package selection and local DEBs for offline repair if the installer removes Office.
install -d "$r/usr/share/lunix/office-debs"
for deb in "${office_debs[@]}"; do install -m644 "$deb" "$r/usr/share/lunix/office-debs/$(basename "$deb")"; done
cp "$r/usr/share/applications/lunix-openoffice.desktop" "$r/usr/share/lunix/office.desktop"
office_pkgs=()
for deb in "${office_debs[@]}"; do office_pkgs+=("$(dpkg-deb -f "$deb" Package)"); done
chroot "$r" apt-mark manual curl ca-certificates "${office_pkgs[@]}"
# Package the custom desktop entry so installer cleanup cannot treat it as an unmanaged launcher.
integration=$(mktemp -d)
install -d "$integration/DEBIAN" "$integration/usr/share/applications"
cp "$r/usr/share/applications/lunix-openoffice.desktop" "$integration/usr/share/applications/"
if [[ -f "$r/usr/share/pixmaps/lunix-openoffice.png" ]]; then
  install -Dm644 "$r/usr/share/pixmaps/lunix-openoffice.png" "$integration/usr/share/pixmaps/lunix-openoffice.png"
fi
depends=$(IFS=,; echo "curl, ca-certificates,${office_pkgs[*]}")
printf 'Package: lunix-office-integration\nVersion: 1.0\nArchitecture: all\nMaintainer: Lunix OS\nDepends: %s\nDescription: Integração do Apache OpenOffice ao Lunix OS\n' "$depends" > "$integration/DEBIAN/control"
dpkg-deb --build --root-owner-group "$integration" "$r/usr/share/lunix/office-debs/lunix-office-integration.deb"
rm -rf "$integration"
chroot "$r" apt-get -o Dpkg::Use-Pty=0 install -y /usr/share/lunix/office-debs/lunix-office-integration.deb
chroot "$r" apt-mark manual lunix-office-integration
(cd "$r/usr/share/lunix/office-debs"; sha256sum ./*.deb > SHA256SUMS)
chroot "$r" /usr/bin/curl --version
rm -rf "$r/tmp/lunix-office"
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
