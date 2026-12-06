#!/usr/bin/env bash
set -Eeuo pipefail
r=${1:?root required}
# Configure language before the graphical session starts.
install -d "$r/etc/default" "$r/etc/skel/.config"
printf 'LANG=pt_BR.UTF-8\nLANGUAGE=pt_BR:pt\n' > "$r/etc/default/locale"
printf 'XKBMODEL="abnt2"\nXKBLAYOUT="br"\nXKBVARIANT=""\nXKBOPTIONS=""\n' > "$r/etc/default/keyboard"
printf '[Translations]\nLANGUAGE=pt_BR:pt\n[Formats]\nLANG=pt_BR.UTF-8\n' > "$r/etc/skel/.config/plasma-localerc"
printf '[Layout]\nUse=true\nLayoutList=br\nModel=abnt2\n' > "$r/etc/skel/.config/kxkbrc"
# Generate locale using the target's own libc.
chroot "$r" locale-gen pt_BR.UTF-8
if [[ -f "$r/usr/share/zoneinfo/America/Sao_Paulo" ]]; then
  ln -sfn /usr/share/zoneinfo/America/Sao_Paulo "$r/etc/localtime"
  printf 'America/Sao_Paulo\n' > "$r/etc/timezone"
fi
chroot "$r" locale -a | grep -Eiq '^pt_BR\.(utf8|UTF-8)
# Record available translations in the build log; no claim of full coverage.
find "$r/usr/share/locale/pt_BR" -name '*.mo' -print | head -n 30 || true
find "$r/usr/share" -iname '*pt_BR*.qm' -print | head -n 30 || true


# Record available translations in the build log; no claim of full coverage.
find "$r/usr/share/locale/pt_BR" -name '*.mo' -print | head -n 30 || true
find "$r/usr/share" -iname '*pt_BR*.qm' -print | head -n 30 || true
