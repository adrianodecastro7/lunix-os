#!/usr/bin/env bash
set -Eeuo pipefail
if [[ $EUID == 0 ]]; then echo 'Execute como usuário da sessão gráfica, sem sudo.'; exit 1; fi
if ! grep -Eq '(^|[[:space:]])(boot=casper|BOOT_IMAGE=/casper/[^[:space:]]+)([[:space:]]|$)' /proc/cmdline; then echo 'Teste restrito à sessão Live USB. Não altera perfis instalados.'; exit 1; fi
log="$HOME/lunix-alpha4-diagnostico.txt"
echo "Para salvar o diagnóstico: bash testar-interface.sh 2>&1 | tee $log"
echo 'Lunix Alpha 4 — diagnóstico'
date -Is
plasmashell --version
echo "Desktop: ${XDG_CURRENT_DESKTOP:-}; sessão: ${XDG_SESSION_TYPE:-}"
QDBUS=$(command -v qdbus || command -v qdbus-qt5 || true)
[[ -n "$QDBUS" ]] || { echo 'qdbus indisponível'; exit 1; }
"$QDBUS" org.kde.plasmashell /PlasmaShell
echo 'Painéis antes:'
"$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'print(JSON.stringify(panels().map(function(p){return {id:p.id,location:p.location};})))'
for p in kickoff appmenu panelspacer systemtray digitalclock kickerdash icontasks trash; do
  [[ -d "/usr/share/plasma/plasmoids/org.kde.plasma.$p" ]] || { echo "Plugin ausente: $p"; exit 1; }
done
backup=$(mktemp -d "$HOME/lunix-alpha4-backup.XXXXXX")
for file in plasma-org.kde.plasma.desktop-appletsrc plasmashellrc kwinrc kdeglobals; do
  [[ ! -f "$HOME/.config/$file" ]] || cp -a "$HOME/.config/$file" "$backup/"
done
echo "Backup: $backup"
layout=$(cat <<'LUNIX_JS'
// Plasma 5.27: create and validate replacement panels before removing originals.
var old = panels();
var created = [];
function add(p, name) {
    var w = p.addWidget(name);
    if (!w || !w.id) throw new Error("Widget unavailable: " + name);
    return w;
}
try {
    var top = new Panel;
    created.push(top);
    top.location = "top";
    top.height = 34;
    var menu = add(top, "org.kde.plasma.kickoff");
    menu.currentConfigGroup = ["General"];
    menu.writeConfig("icon", "lunix");
    add(top, "org.kde.plasma.appmenu");
    add(top, "org.kde.plasma.panelspacer");
    add(top, "org.kde.plasma.systemtray");
    add(top, "org.kde.plasma.digitalclock");
    var dock = new Panel;
    created.push(dock);
    dock.location = "bottom";
    dock.height = 64;
    dock.alignment = "center";
    dock.minimumLength = 380;
    dock.maximumLength = 700;
    var launch = add(dock, "org.kde.plasma.kickerdash");
    launch.currentConfigGroup = ["General"];
    launch.writeConfig("customButtonImage", "/usr/share/lunix/luna.png");
    launch.writeConfig("useCustomButtonImage", true);
    var tasks = add(dock, "org.kde.plasma.icontasks");
    tasks.currentConfigGroup = ["General"];
    tasks.writeConfig("launchers", "applications:org.kde.dolphin.desktop,applications:firefox.desktop,applications:systemsettings.desktop,applications:lunix-apps.desktop");
    add(dock, "org.kde.plasma.trash");
    for (var i=0;i<old.length;i++) old[i].remove();
    print("LUNIX_LAYOUT_OK");
} catch(e) {
    for(var j=0;j<created.length;j++) created[j].remove();
    print("LUNIX_LAYOUT_ERROR: "+e);
    throw e;
}

LUNIX_JS
)
result=$("$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$layout" 2>&1) || { echo "$result"; exit 1; }
echo "$result"
echo 'Painéis depois:'
"$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'print(JSON.stringify(panels().map(function(p){return {id:p.id,location:p.location,widgets:p.widgets().map(function(w){return w.type;})};})))'
command -v plasma-apply-colorscheme >/dev/null && plasma-apply-colorscheme LunixDark || true
kwriteconfig5 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft XIA
kwriteconfig5 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight ""
"$QDBUS" org.kde.KWin /KWin reconfigure || true
echo "Diagnóstico salvo em $log. Em sessão Live sem persistência, reiniciar restaura o estado original."
