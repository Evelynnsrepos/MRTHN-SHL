import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell.Networking
import Quickshell.Bluetooth
import "../../Services/kit.js" as KitJs

// Quick switches as ability tiles: a dithered face that lights up while it is on, its state in the
// key under it, waiting messages in the circle above.
KitBase {
    id: root
    readonly property var list: [
        { icon: "wifi", wide: 84, on: Networking.wifiEnabled, go: () => Networking.wifiEnabled = !Networking.wifiEnabled },
        { icon: Audio.muted ? "mute" : "sound", wide: 118, on: Audio.ready && !Audio.muted, go: () => Audio.toggleMute() },
        { icon: "quiet", wide: 84, on: Notifs.dnd, go: () => Notifs.dnd = !Notifs.dnd },
        { icon: "bt", wide: 60, on: !!Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled, go: () => { if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled; } }]
    art: Qt.size(400, 112); clickable: true
    Plus { x: 8; y: 50 }
    Plus { x: 392; y: 50 }
    Rectangle {
        x: 26; width: 28; height: 28; radius: 14; color: Notifs.unread ? root.tone : "transparent"; border.color: root.paper; border.width: 2
        MText { anchors.centerIn: parent; text: Math.min(99, Notifs.unread); font.weight: Font.Bold; color: Notifs.unread ? root.onTone : Theme.ink }
    }
    Row {
        x: 22; y: 34; spacing: 5
        Repeater {
            model: root.list.length
            Item {
                id: tile
                required property int index
                readonly property var e: root.list[index]
                width: e.wide; height: 76
                Rectangle {
                    width: parent.width; height: 50; color: Qt.tint(Theme.bg, Qt.alpha(root.paper, tile.e.on ? 0.75 : 0.3)); border.color: root.paper; border.width: ma.containsMouse ? 2 : 1
                    Pen { anchors { fill: parent; margins: 1 } zoom: root.zoom; deps: [root.paper, tile.e.on]; pen: g => { g.fillStyle = Qt.alpha(root.paper, tile.e.on ? 1 : 0.35); KitJs.dither(g, width, height, 2, (x, y) => 0.15 + 0.7 * x / width); } }
                    Rectangle { y: 46; width: parent.width; height: 4; color: tile.e.on ? root.tone : Qt.alpha(Theme.ink, 0.5) }
                    Icon { anchors.centerIn: parent; size: 30; name: tile.e.icon; color: Theme.bg; stroke: 2.8 }
                }
                Keycap { y: 56; anchors.horizontalCenter: parent.horizontalCenter; text: tile.e.on ? "ON" : "OFF"; onClicked: tile.e.go() }
                MouseArea { id: ma; width: parent.width; height: 50; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tile.e.go() }
            }
        }
    }
}
