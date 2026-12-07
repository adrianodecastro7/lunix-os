#!/usr/bin/env bash
set -Eeuo pipefail
r=$(realpath "$1")
[[ "$r" != / && -d "$r/usr/share/lunix" ]]
p="$r/usr/share/plasma/look-and-feel/org.lunix.splash"
install -d "$p/contents/splash" "$r/etc/xdg" "$r/etc/skel/.config"
cat > "$p/metadata.json" <<'EOF'
{"KPlugin":{"Id":"org.lunix.splash","Name":"Lunix OS","Description":"Lunix OS 1.0 - Luna","Version":"1.0","License":"GPL-3.0-or-later"},"KPackageStructure":"Plasma/LookAndFeel"}
EOF
cat > "$p/contents/splash/Splash.qml" <<'EOF'
import QtQuick 2.12
Item {
    id: root
    property int stage: 0
    Rectangle {
        anchors.fill: parent
        color: "#191D24"
        Column {
            anchors.centerIn: parent
            spacing: 18
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                source: "file:///usr/share/lunix/luna.png"
                width: 144; height: 118
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Lunix <font color='#F7941D'>OS</font>"
                textFormat: Text.RichText
                font.pixelSize: 46; font.bold: true; color: "white"
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "1.0 — Luna"
                color: "#eeeeee"; font.pixelSize: 20
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Simplicidade por natureza"
                color: "#cccccc"; font.pixelSize: 16
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 180; height: 4; radius: 2; color: "#444952"
                Rectangle {
                    width: parent.width * Math.min(1, Math.max(0.08, root.stage / 6))
                    height: parent.height; radius: 2; color: "#BD895A"
                    Behavior on width { NumberAnimation { duration: 250 } }
                }
            }
        }
    }
}
EOF
printf '[KSplash]\nEngine=KSplashQML\nTheme=org.lunix.splash\n' > "$r/etc/xdg/ksplashrc"
cp "$r/etc/xdg/ksplashrc" "$r/etc/skel/.config/ksplashrc"
