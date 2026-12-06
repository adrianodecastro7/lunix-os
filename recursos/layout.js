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
    var launch = add(dock, "org.kde.plasma.kickerdash");
    launch.currentConfigGroup = ["General"];
    launch.writeConfig("customButtonImage", "/usr/share/lunix/luna.png");
    launch.writeConfig("useCustomButtonImage", true);
    launch.writeConfig("icon", "/usr/share/lunix/luna.png");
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
