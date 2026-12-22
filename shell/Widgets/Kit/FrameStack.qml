import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components

// Your workspaces as frames standing one behind the other, the one you are on in color. Click one
// to go there.
KitBase {
    id: root
    readonly property var list: frame ? frame.workspaces.slice(0, 8) : []
    art: Qt.size(170 + list.length * 54, 152 + list.length * 26); clickable: true
    Repeater {
        model: root.list.length
        Rectangle {
            id: f
            required property int index
            readonly property var ws: root.list[index]
            readonly property bool on: !!ws && ws.isActive
            x: index * 54 + 4; y: index * 26 + 30; width: 150; height: 92
            color: on ? root.tone : Qt.alpha(Theme.bg, 0.86); border.color: on ? root.tone : Theme.ink; border.width: 2; antialiasing: true
            transform: Matrix4x4 { matrix: Qt.matrix4x4(1, 0, 0, 0, -0.2, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
            Word { x: 12; y: 10; text: String(f.ws ? f.ws.idx : 0).padStart(2, "0"); font.pixelSize: 32; color: f.on ? root.onTone : Theme.ink }
            Micro { x: 14; y: 54; width: 124; raw: f.ws ? f.ws.name || "" : ""; maxLength: 16; font.pixelSize: 13; color: f.on ? root.onTone : Theme.ink }
            Row { x: 14; y: 74; spacing: 4; Repeater { model: f.ws ? Math.min(12, Compositor.windowsFor(f.ws.id).length) : 0; Rectangle { width: 6; height: 6; color: f.on ? root.onTone : root.tone } } }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (f.ws) Compositor.focusWorkspace(f.ws) }
        }
    }
}
