#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "$0")"
work=$(mktemp -d "${RUNNER_TEMP:-/tmp}/lunix.XXXXXX")
trap 'sudo umount "$work/media" 2>/dev/null || true; sudo rm -rf "$work"' EXIT
mkdir -p dist "$work/media"
(cd recursos && sha256sum -c graficos.sha256)
name=kubuntu-24.04.5-desktop-amd64.iso
curl -fL --retry 3 "https://cdimage.ubuntu.com/kubuntu/releases/24.04/release/$name" -o "$work/base.iso"
echo "ae59e59c54337bcd8f8e60825b4a3f58797121ae0e89855524ffc92b8075c1d6  $work/base.iso" | sha256sum -c -
sudo mount -o loop,ro "$work/base.iso" "$work/media"
ls -lh "$work/media/casper"
mapfile -t layers < <(find "$work/media/casper" -maxdepth 1 -name '*.squashfs' -type f)
if [[ ${#layers[@]} != 1 ]]; then
  echo 'Layout de múltiplas camadas: interrompendo para revisão, sem produzir ISO incorreta.'
  exit 2
fi
rel=${layers[0]#"$work/media/"}
sudo unsquashfs -d "$work/root" "${layers[0]}"
r="$work/root"
[[ -d "$r/usr/share/plasma" && -f "$r/etc/os-release" ]]
sudo install -Dm644 recursos/LunixDark.colors "$r/usr/share/color-schemes/LunixDark.colors"
sudo install -Dm644 aplicativos.tsv "$r/usr/share/lunix/aplicativos.tsv"
sudo install -Dm755 primeira-sessao.sh "$r/usr/local/bin/lunix-primeira-sessao"
sudo install -Dm644 lunix-primeira-sessao.desktop "$r/etc/xdg/autostart/lunix-primeira-sessao.desktop"
sudo install -Dm644 recursos/LunixLight.colors "$r/usr/share/color-schemes/LunixLight.colors"
sudo install -Dm644 recursos/layout.js "$r/usr/share/lunix/layout.js"
sudo install -Dm644 recursos/sobre.html "$r/usr/share/lunix/sobre.html"
sudo install -Dm644 recursos/lunix-about.desktop "$r/usr/share/applications/lunix-about.desktop"
sudo install -Dm644 recursos/wallpaper.jpg "$r/usr/share/lunix/wallpaper.jpg"
sudo install -Dm644 recursos/luna.png "$r/usr/share/lunix/luna.png"
sudo install -Dm644 recursos/luna.png "$r/usr/share/pixmaps/lunix.png"
sudo install -Dm755 recursos/lunix-apps.sh "$r/usr/local/bin/lunix-apps"
sudo install -Dm755 recursos/lunix-central.py "$r/usr/local/bin/lunix-central"
sudo install -Dm755 recursos/lunix-instalar.sh "$r/usr/local/libexec/lunix-instalar"
sudo install -Dm644 recursos/lunix-apps.desktop "$r/usr/share/applications/lunix-apps.desktop"
sudo install -Dm644 recursos/ALPHA3.md "$r/usr/share/lunix/ALPHA3.md"
sudo bash recursos/telas-sistema.sh "$r"
sudo bash recursos/ksplash-lunix.sh "$r"
sudo install -Dm644 recursos/INICIALIZACAO.md "$r/usr/share/lunix/INICIALIZACAO.md"
sudo install -Dm644 recursos/catalogo.html "$r/usr/share/lunix/catalogo.html"
sudo install -Dm644 recursos/lunix-catalogo.desktop "$r/usr/share/applications/lunix-catalogo.desktop"
sudo install -Dm755 recursos/lunix-launchpad.py "$r/usr/local/bin/lunix-launchpad"
sudo install -Dm644 recursos/lunix-launchpad.desktop "$r/usr/share/applications/lunix-launchpad.desktop"
sudo install -Dm644 recursos/lunix-browser.desktop "$r/usr/share/applications/lunix-browser.desktop"
sudo bash recursos/identidade.sh "$r"
sudo bash recursos/ajustes-alpha6.sh "$r"
sudo install -Dm755 recursos/lunix-boas-vindas.py "$r/usr/local/bin/lunix-boas-vindas"
sudo install -Dm644 recursos/lunix-boas-vindas.desktop "$r/usr/share/applications/lunix-boas-vindas.desktop"
sudo bash recursos/auditar-recepcao.sh "$r" > dist/recepcao-auditoria.txt
sudo chroot "$r" dpkg-query -W kubuntu-installer-prompt >> dist/recepcao-auditoria.txt || true
sudo find "$r/usr/share/plymouth/themes" -maxdepth 2 -name "*.plymouth" -printf "%P\n" > dist/plymouth-auditoria.txt
ls -lh "$work/media/casper/" >> dist/plymouth-auditoria.txt
sudo bash recursos/portugues-br.sh "$r"
# Read-only audit: record actual Calamares configuration and original package manifests.
{
  echo '=== Configuração do Calamares ==='
  sudo find "$r/etc/calamares" -maxdepth 3 -type f -name '*.conf' -print
  sudo grep -RniE 'autoremove|manifest|openoffice|remove|purge|unpackfs|packages|sources' "$r/etc/calamares" --include='*.conf' || true
  echo '=== Manifestos originais ==='
  find "$work/media/casper" -maxdepth 1 -name '*manifest*' -print
  for m in "$work/media/casper/"*manifest*; do
    [[ -f "$m" ]] || continue
    echo "=== $(basename "$m") ==="
    grep -Ei '^(curl|libcurl|openoffice|libreoffice|calamares)' "$m" || true
  done
  echo '=== Pacotes explícitos Lunix ==='
  sudo cat "$r/usr/share/lunix/pacotes-preservar.txt"
  echo '=== Pacotes efetivamente instalados ==='
  sudo chroot "$r" dpkg-query -W curl ca-certificates openoffice
} > dist/retencao-pacotes.txt
sudo test -x "$r/usr/bin/curl"
sudo test -x "$r/opt/openoffice4/program/soffice"
sudo test -s "$r/etc/apparmor.d/brave"
sudo test -x "$r/opt/ExifCleaner/exifcleaner"
sudo install -Dm644 recursos/lunix-exifcleaner.apparmor "$r/etc/apparmor.d/lunix-exifcleaner"
sudo chroot "$r" /usr/sbin/apparmor_parser -Q -T -K /etc/apparmor.d/lunix-exifcleaner
sudo install -Dm644 recursos/lunix-exifcleaner.service "$r/etc/systemd/system/lunix-exifcleaner.service"
sudo mkdir -p "$r/etc/systemd/system/multi-user.target.wants"
sudo ln -sfn ../lunix-exifcleaner.service "$r/etc/systemd/system/multi-user.target.wants/lunix-exifcleaner.service"
sudo install -Dm644 recursos/lunix-brave-profile.service "$r/etc/systemd/system/lunix-brave-profile.service"
sudo mkdir -p "$r/etc/systemd/system/multi-user.target.wants"
sudo ln -sfn ../lunix-brave-profile.service "$r/etc/systemd/system/multi-user.target.wants/lunix-brave-profile.service"
sudo chroot "$r" /usr/bin/python3 -c "from PyQt5 import QtWidgets; from gi.repository import Gio"
sudo chroot "$r" env QT_QPA_PLATFORM=offscreen /usr/bin/python3 -c "from PyQt5.QtWidgets import QApplication; a=QApplication([]); print('Qt OK')"
sudo test -s "$r/usr/share/lunix/wallpaper.jpg"
sudo test -s "$r/usr/share/lunix/luna.png"
sudo test -x "$r/usr/local/bin/lunix-launchpad"
sudo chroot "$r" env QT_QPA_PLATFORM=offscreen HOME=/tmp XDG_CONFIG_HOME=/tmp/lunix-test XDG_CURRENT_DESKTOP=KDE /usr/local/bin/lunix-launchpad --self-test
sudo chroot "$r" env QT_QPA_PLATFORM=offscreen HOME=/tmp /usr/local/bin/lunix-boas-vindas --self-test
sudo chroot "$r" env QT_QPA_PLATFORM=offscreen HOME=/tmp /usr/local/bin/lunix-central --self-test
# Save an inventory even if the final image fails to build.
sudo chroot "$r" dpkg-query -W -f='${Package}\t${Version}\t${db:Status-Status}\n' > dist/pacotes-auditoria.tsv
sudo find "$r/etc/calamares/branding" -maxdepth 3 -type f -printf '%P\n' > dist/calamares-auditoria.txt
if [[ -f "$work/media/casper/filesystem.manifest" ]]; then
  sudo chroot "$r" dpkg-query -W -f='${Package} ${Version}\n' > "$work/filesystem.manifest"
fi
sudo mksquashfs "$r" "$work/new.squashfs" -noappend -comp xz -processors 2
sudo du -sx --block-size=1 "$r" | cut -f1 > "$work/filesystem.size"
args=(-map "$work/new.squashfs" "/$rel")
if [[ -f "$work/filesystem.manifest" ]]; then args+=(-map "$work/filesystem.manifest" /casper/filesystem.manifest); fi
if [[ -f "$work/media/casper/filesystem.size" ]]; then args+=(-map "$work/filesystem.size" /casper/filesystem.size); fi
if [[ -f "$work/media/boot/grub/grub.cfg" ]]; then
  python3 recursos/personalizar-grub.py "$work/media/boot/grub/grub.cfg" "$work/grub.cfg"
  args+=(-map "$work/grub.cfg" /boot/grub/grub.cfg)
fi
if [[ -f "$work/media/md5sum.txt" ]]; then
python3 - "$work" "$rel" <<'PY'
import sys,pathlib,hashlib
w=pathlib.Path(sys.argv[1]); rel=sys.argv[2]
repl={rel:w/'new.squashfs'}
if (w/'filesystem.manifest').exists(): repl['casper/filesystem.manifest']=w/'filesystem.manifest'
if (w/'grub.cfg').exists(): repl['boot/grub/grub.cfg']=w/'grub.cfg'
if (w/'media/casper/filesystem.size').exists(): repl['casper/filesystem.size']=w/'filesystem.size'
with (w/'md5sum.txt').open('w') as out:
 for line in (w/'media/md5sum.txt').read_text().splitlines():
  parts=line.split(maxsplit=1)
  if len(parts)==2 and parts[1].lstrip('*').removeprefix('./') in repl:
   with repl[parts[1].lstrip('*').removeprefix('./')].open('rb') as f: digest=hashlib.file_digest(f,'md5').hexdigest()
   line=digest+'  '+parts[1].lstrip('*')
  out.write(line+'\n')
PY
args+=(-map "$work/md5sum.txt" /md5sum.txt)
fi
sudo rm -rf "$r"
out="$work/Lunix_OS_1.0_Luna_Alpha8.2_amd64.iso"
xorriso -indev "$work/base.iso" -outdev "$out" "${args[@]}" -boot_image any replay -commit -end
xorriso -indev "$out" -report_el_torito plain > dist/boot-report.txt 2>&1
grep -q 'El Torito boot img' dist/boot-report.txt
(cd "$work"; sha256sum "$(basename "$out")") > dist/SHA256SUMS
split -b 1800M -d -a 2 "$out" "dist/$(basename "$out").part"
