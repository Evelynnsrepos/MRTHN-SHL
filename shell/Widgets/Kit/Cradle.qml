import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import "../../Services/sys.js" as SysJs

// How full the disk is, as a level with what is left on the tag.
KitBase {
    id: root
    readonly property color hue: Sys.disk >= 90 ? Theme.alarm : root.tone
    art: Qt.size(440, 112)
    Watch { target: Sys }
    Rectangle { width: 440; height: 112; color: Qt.alpha(Theme.bg, 0.92) }
    Micro { x: 16; y: 14; text: "DISK LEVEL"; font.pixelSize: 13; color: Qt.alpha(Theme.ink, 0.6) }
    Micro { x: 16; y: 36; text: Sys.disk < 0 ? "--" : Sys.disk + "%"; font.pixelSize: 22; color: root.hue }
    Micro { x: 16; y: 62; text: Sys.diskSize > 0 ? Math.round(Sys.diskUsed / 1048576) + "/" + Math.round(Sys.diskSize / 1048576) + " G" : ""; font.pixelSize: 13; color: root.hue }
    Rectangle {
        x: 118; y: 36; width: 230; height: 42; color: root.dark
        Rectangle { width: parent.width * Math.max(0, Sys.disk) / 100; height: 42; color: Qt.alpha(root.hue, 0.45) }
        Rectangle { x: Math.max(0, parent.width * Math.max(0, Sys.disk) / 100 - 8); width: 8; height: 42; color: root.hue }
    }
    Tag { x: 360; y: 42; size: 20; text: Sys.diskSize > 0 ? SysJs.gb(Sys.diskSize - Sys.diskUsed).replace(/\.\dG/, "G") : "--"; color: root.hue }
    Micro { x: 118; y: 86; text: Sys.disk >= 90 ? "ALMOST FULL" : "FREE SPACE ON THE TAG"; font.pixelSize: 12; color: Qt.alpha(Theme.ink, 0.6) }
}
