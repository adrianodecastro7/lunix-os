#!/usr/bin/env bash
set -Eeuo pipefail
r=${1:?root required}
[[ -d "$r/usr/share/plasma" && -d "$r/etc" ]]
# Preserve upstream package-management and release metadata.
install -d "$r/usr/share/lunix"
cat > "$r/usr/share/lunix/identidade.txt" <<'EOF'
Lunix OS 1.0 — Luna (Alpha 4)
Simplicidade por natureza.
Base: Kubuntu / Ubuntu 24.04 LTS
EOF
# Rename visible installer shortcuts, without changing installer execution.
python3 - "$r" <<'PY'
import pathlib, re, sys
r=pathlib.Path(sys.argv[1])
for base in ('usr/share/applications','etc/skel/Desktop','etc/skel/Área de Trabalho','usr/share/livecd'):
 p=r/base
 if not p.is_dir(): continue
 for f in p.rglob('*.desktop'):
  if f.is_symlink(): continue
  t=f.read_text(errors='replace')
  if not re.search(r'^Name(?:\[[^\]]+\])?=.*(?:Install|Instalar).*Kubuntu',t,re.M|re.I): continue
  t=re.sub(r'^(Name(?:\[[^\]]+\])?=.*)Kubuntu[^\n]*',r'\1Lunix OS 1.0 — Luna',t,flags=re.M)
  t=re.sub(r'^Icon=.*$','Icon=lunix',t,flags=re.M)
  f.write_text(t)
PY
# User-facing shortcuts; no writes to disks or accounts.
install -d "$r/etc/skel/Desktop"
for item in home computer trash; do
 case "$item" in
 home) name='Pasta Pessoal'; icon=user-home; url='file:$HOME';;
 computer) name='Computador'; icon=computer; url='file:///';;
 trash) name='Lixeira'; icon=user-trash; url='trash:/';;
 esac
 if [[ $item == home ]]; then
  printf '[Desktop Entry]\nType=Application\nName=%s\nIcon=%s\nExec=dolphin\nTerminal=false\n' "$name" "$icon" > "$r/etc/skel/Desktop/lunix-$item.desktop"
 else
  printf '[Desktop Entry]\nType=Link\nName=%s\nIcon=%s\nURL=%s\n' "$name" "$icon" "$url" > "$r/etc/skel/Desktop/lunix-$item.desktop"
 fi
 chmod 755 "$r/etc/skel/Desktop/lunix-$item.desktop"
done
