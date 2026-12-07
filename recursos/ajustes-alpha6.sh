#!/usr/bin/env bash
set -Eeuo pipefail
r=$(realpath "$1")
[[ "$r" != / && -d "$r/usr/share/lunix" ]]
# Disable release migration only, not package/security updates.
if [[ -f "$r/etc/update-manager/release-upgrades" ]]; then
  sed -i 's/^Prompt=.*/Prompt=never/' "$r/etc/update-manager/release-upgrades"
fi
# Explicit icon names, instead of a shared installer arrow.
sed -i 's/^Icon=.*/Icon=applications-internet/' "$r/usr/share/applications/lunix-catalogo.desktop"
sed -i 's/^Icon=.*/Icon=system-software-install/' "$r/usr/share/applications/lunix-apps.desktop"
# Session names are display labels only.
for f in "$r"/usr/share/xsessions/*.desktop; do
  [[ -f "$f" ]] || continue
  sed -i -E '/^Name(\[[^]]+\])?=/s/Kubuntu Live Environment/Lunix OS - Sessao Live/' "$f"
done
# Suppress the stock KDE introduction at first login, not KDE itself.
for f in "$r"/etc/xdg/autostart/*welcome*.desktop; do
  [[ -f "$f" ]] || continue
  if grep -qi 'plasma-welcome' "$f"; then
    install -d "$r/etc/skel/.config/autostart"
    printf '[Desktop Entry]\nType=Application\nName=Boas-vindas KDE\nHidden=true\n' > "$r/etc/skel/.config/autostart/$(basename "$f")"
  fi
done

# Lock screen: independent of the SDDM greeter. Keep authentication unchanged.
install -d "$r/etc/xdg" "$r/etc/skel/.config"
for dest in "$r/etc/xdg/kscreenlockerrc" "$r/etc/skel/.config/kscreenlockerrc"; do
  cat > "$dest" <<'EOF'
[Greeter]
WallpaperPlugin=org.kde.image

[Greeter][Wallpaper][org.kde.image][General]
Image=file:///usr/share/lunix/wallpaper.jpg
EOF
done
