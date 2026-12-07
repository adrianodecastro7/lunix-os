#!/usr/bin/env bash
set -Eeuo pipefail
r=${1:?root required}
[[ -d "$r/usr/share/plasma" && -d "$r/etc" ]]
# Preserve upstream package-management and release metadata.
install -d "$r/usr/share/lunix"
cat > "$r/usr/share/lunix/identidade.txt" <<'EOF'
Lunix OS 1.0 — Luna (Alpha 8.1)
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

# Calamares: edit display strings only, leaving module names and paths intact.
python3 - "$r" <<'PY'
import pathlib,re,sys,shutil
r=pathlib.Path(sys.argv[1])
p=r/'etc/calamares/branding/kubuntu/branding.desc'
if p.is_file():
 t=p.read_text()
 names={'productName':'Lunix OS','shortProductName':'Lunix OS','version':'1.0','shortVersion':'1.0','versionedName':'Lunix OS 1.0 — Luna','shortVersionedName':'Lunix OS 1.0'}
 for k,v in names.items():
  t=re.sub(r'^([ \t]*'+k+r':[ \t]*).+$',lambda m:m[1]+'"'+v+'"',t,flags=re.M)
 for k in ('productLogo','productIcon'):
  t=re.sub(r'^([ \t]*'+k+r':[ \t]*).+$',lambda m:m[1]+'"lunix.png"',t,flags=re.M)
 shutil.copyfile(r/'usr/share/lunix/luna.png',p.parent/'lunix.png')
 p.write_text(t)
else:
 print('AVISO: branding Calamares não encontrado; manter configuração original')
PY

# Preserve the Calamares slideshow API and replace only the visual component.
python3 - "$r" <<'PYSLIDES'
import pathlib,re,sys
r=pathlib.Path(sys.argv[1]);p=r/'etc/calamares/branding/kubuntu/branding.desc'
if not p.is_file(): raise SystemExit('Calamares branding ausente')
t=p.read_text()
m=re.search(r'^\s*slideshow:\s*["\']?([^"\'\s#]+)',t,re.M)
if not m:
 print('AVISO: slideshow não declarado; configuração original preservada')
else:
 q=p.parent/m.group(1)
 if q.is_file() and q.suffix=='.qml':
  original=q.read_text()
  if 'presentation' in original or 'Presentation' in original:
   print('AVISO: slideshow possui API específica; revisão necessária:',q)
  else:
   q.write_text("""import QtQuick 2.0
Rectangle {
    color: "#191d24"
    property int current: 0
    property var titles: ["Bem-vindo ao Lunix OS", "Simplicidade por natureza", "Seus aplicativos", "Arquivos e produtividade", "Seu sistema, suas escolhas", "Tudo pronto para começar"]
    property var descriptions: ["Lunix OS 1.0 — Luna", "Uma experiência limpa, familiar e em português.", "Navegue, ouça música e organize seus documentos.", "Encontre seus aplicativos na Launchpad.", "Personalize o ambiente no painel de configurações.", "A instalação está preparando o seu computador."]
    Timer { interval: 10000; running: true; repeat: true; onTriggered: parent.current = (parent.current + 1) % 6 }
    Column {
        anchors.centerIn: parent
        width: parent.width * 0.85
        spacing: 18
        Image { source: "lunix.png"; width: 110; height: 110; fillMode: Image.PreserveAspectFit; anchors.horizontalCenter: parent.horizontalCenter }
        Text { text: titles[current]; color: "#ffffff"; font.pixelSize: 27; font.bold: true; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap }
        Text { text: descriptions[current]; color: "#bd895a"; font.pixelSize: 18; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap }
    }
}
""")
   print('Slideshow Lunix:',q)
 else: print('AVISO: arquivo de slideshow não identificado:',q)
PYSLIDES
