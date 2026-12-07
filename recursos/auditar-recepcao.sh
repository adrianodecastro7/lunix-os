#!/usr/bin/env bash
set -eu
r="$1"
echo '=== Arquivos do componente Experimentar ou instalar ==='
chroot "$r" dpkg-query -L kubuntu-installer-prompt || true
echo '=== Entradas de sessão ==='
grep -H -E '^(Name|Exec)=' "$r"/usr/share/xsessions/*.desktop || true
echo '=== Inicialização automática ==='
grep -rilE 'installer-prompt|plasma-welcome' "$r/etc/xdg/autostart" "$r/usr/share/xsessions" "$r/usr/share/wayland-sessions" 2>/dev/null || true
