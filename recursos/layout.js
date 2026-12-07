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
    menu.writeConfig("icon", "start-here");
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
    if (typeof dock.floating !== "undefined") dock.floating = true;
    var tasks = add(dock, "org.kde.plasma.icontasks");
    tasks.currentConfigGroup = ["General"];
    tasks.writeConfig("launchers", ["applications:lunix-launchpad.desktop", "applications:org.kde.dolphin.desktop", "applications:brave-browser.desktop", "applications:systemsettings.desktop", "applications:lunix-apps.desktop"]);
    add(dock, "org.kde.plasma.trash");
    for (var i=0;i<old.length;i++) old[i].remove();
    // Folder View: arrange the existing desktop files in vertical columns.
    try {
        var ds = desktops();
        for (var k=0;k<ds.length;k++) {
            if (ds[k].wallpaperPlugin === undefined) continue;
            ds[k].currentConfigGroup = ["General"];
            ds[k].writeConfig("arrangement", 1);
            ds[k].writeConfig("alignment", 0);
            ds[k].writeConfig("sortMode", -1);
        }
    } catch (desktopError) { print("LUNIX_DESKTOP_WARNING: "+desktopError); }
    print("LUNIX_LAYOUT_OK");
} catch(e) {
    for(var j=0;j<created.length;j++) created[j].remove();
    print("LUNIX_LAYOUT_ERROR: "+e);
    throw e;
}
