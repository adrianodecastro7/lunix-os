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
  printf '[Theme]\nCurrent=lunix\n' > "$r/etc/sddm.conf.d/99-lunix.conf"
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
title = Image.Text("Lunix OS 1.0 - Luna", 1, 1, 1);
label = Sprite(title);
label.SetX(Window.GetWidth()/2-title.GetWidth()/2);
label.SetY(Window.GetHeight()/2+logo.GetHeight()/2+18);
EOF
cp "$r/usr/share/lunix/luna.png" "$p/logo.png"

# Configure original Kubuntu wallpaper package paths to prevent the stock image
# flashing before the first-session layout is applied. Preserve package metadata.
python3 - "$r" <<'PY'
from pathlib import Path
import sys, shutil
r=Path(sys.argv[1])
for p in (r/'usr/share/wallpapers').glob('Kubuntu*'):
    if not p.is_dir(): continue
    for img in p.glob('contents/images*/*'):
        if img.is_file() and not img.is_symlink() and img.suffix.lower() in ('.jpg','.jpeg','.png'):
            # Qt detects image format from content. Keep the original path.
            shutil.copyfile(r/'usr/share/lunix/wallpaper.jpg',img)
            print('Wallpaper padrão Lunix:',img.relative_to(r))
PY
# Set the SDDM selection even if upstream created /etc/sddm.conf.
if [[ -d "$dst" && -f "$r/etc/sddm.conf" ]]; then
  python3 - "$r/etc/sddm.conf" <<'PY'
import sys,configparser
from pathlib import Path
p=Path(sys.argv[1])
c=configparser.ConfigParser(interpolation=None,strict=False)
c.optionxform=str
c.read(p)
if not c.has_section('Theme'):c.add_section('Theme')
c.set('Theme','Current','lunix')
with p.open('w') as f:c.write(f,space_around_delimiters=False)
PY
fi
install -Dm644 "$r/usr/share/lunix/luna.png" "$r/etc/skel/.face.icon"
install -Dm644 "$r/usr/share/lunix/luna.png" "$r/usr/share/sddm/faces/lunix.face.icon"

# Activate theme for installed system, without rebuilding the vendor live initrd.
if [[ -x "$r/usr/bin/update-alternatives" ]] && [[ -n $(find "$r/usr/lib" -path '*/plymouth/script.so' -print -quit) ]]; then
  chroot "$r" update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth /usr/share/plymouth/themes/lunix/lunix.plymouth 200
  chroot "$r" update-alternatives --set default.plymouth /usr/share/plymouth/themes/lunix/lunix.plymouth
fi
