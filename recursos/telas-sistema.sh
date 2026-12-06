#!/usr/bin/env bash
set -Eeuo pipefail
r=$(realpath "$1")
[[ "$r" != / && -d "$r/usr/share/lunix" ]]
# Clone Breeze instead of changing the vendor's theme.
src="$r/usr/share/sddm/themes/breeze"
dst="$r/usr/share/sddm/themes/lunix"
if [[ -d "$src" ]]; then
  cp -a "$src" "$dst"
  printf '[General]\ntype=image\nbackground=/usr/share/lunix/wallpaper.jpg\n' > "$dst/theme.conf.user"
  if [[ -f "$dst/metadata.desktop" ]]; then
    sed -i 's/^Name=.*/Name=Lunix OS/;s/^Name\[pt_BR\]=.*/Name[pt_BR]=Lunix OS/' "$dst/metadata.desktop"
  fi
  install -d "$r/etc/sddm.conf.d"
  printf '[Theme]\nCurrent=lunix\n' > "$r/etc/sddm.conf.d/90-lunix.conf"
else
  echo 'AVISO: Breeze não localizado; mantendo tema SDDM original.'
fi
# Keep the original Plymouth boot path intact on the Live image.
# Provide a distinct theme for later validation before activation.
p="$r/usr/share/plymouth/themes/lunix"
install -d "$p"
cat > "$p/lunix.plymouth" <<'EOF'
[Plymouth Theme]
Name=Lunix OS
Description=Lunix OS 1.0 - Luna
ModuleName=script

[script]
ImageDir=/usr/share/plymouth/themes/lunix
ScriptFile=/usr/share/plymouth/themes/lunix/lunix.script
EOF
cat > "$p/lunix.script" <<'EOF'
Window.SetBackgroundTopColor(0.098, 0.114, 0.141);
Window.SetBackgroundBottomColor(0.098, 0.114, 0.141);
logo = Image("logo.png");
factor = Math.Min(Window.GetWidth() * 0.60 / logo.GetWidth(), Window.GetHeight() * 0.36 / logo.GetHeight());
logo = logo.Scale(logo.GetWidth() * factor, logo.GetHeight() * factor);
sprite = Sprite(logo);
sprite.SetX(Window.GetWidth()/2-logo.GetWidth()/2);
sprite.SetY(Window.GetHeight()/2-logo.GetHeight()/2);
fun refresh_callback () {
  sprite.SetOpacity(0.88 + 0.12 * Math.Sin(Plymouth.GetTime()*2));
}
Plymouth.SetRefreshFunction(refresh_callback);
EOF
cp "$r/usr/share/lunix/luna.png" "$p/logo.png"
