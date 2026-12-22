import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components

// Your workspaces as a pick-one row: the one you are on steps forward with its windows on it. Click
// or scroll to switch.
KitBase {
    id: root
    readonly property var list: frame ? frame.workspaces.slice(0, 9) : []
    readonly property int cur: list.findIndex(w => w.isActive)
    art: Qt.size(Math.max(200, list.length * 72 + 72), 186); clickable: true
    Row {
        spacing: 6; height: 150
        Repeater {
            model: root.list.length
            Rectangle {
                id: card
                required property int index
                readonly property var ws: root.list[index]
                readonly property bool on: index === root.cur
                readonly property int wins: ws ? Compositor.windowsFor(ws.id).length : 0
                readonly property color hue: Qt.hsla((root.tone.hslHue + index * 0.17) % 1, 0.75, 0.5, 1)
                anchors.bottom: parent.bottom
                width: on ? 136 : 66; height: on ? 150 : 112; opacity: on || wins ? 1 : 0.4
                Behavior on width { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic } }
                Behavior on height { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic } }
                gradient: Gradient { GradientStop { position: 0; color: card.on ? root.tone : card.hue } GradientStop { position: 0.9; color: Qt.tint(Theme.bg, Qt.alpha(card.hue, 0.15)) } }
                Repeater {      // its windows, one plate each
                    model: Math.min(4, card.wins)
                    Rectangle { required property int index; x: 12 + index * (card.on ? 22 : 8); y: 40 + index * (card.on ? 14 : 8); width: card.on ? 58 : 30; height: card.on ? 38 : 22; color: index === card.wins - 1 ? Theme.ink : Qt.alpha(Theme.bg, 0.8); border.color: Qt.alpha(Theme.ink, 0.5) }
                }
                Micro { x: 6; y: 4; text: card.index + 1; font.pixelSize: card.on ? 22 : 15; color: card.on ? root.onTone : Theme.ink }
                Rectangle { visible: card.on; y: parent.height - 22; width: parent.width; height: 22; color: root.tone; Word { anchors.centerIn: parent; width: Math.min(implicitWidth, 124); raw: card.ws ? card.ws.name || "Sector" : ""; maxLength: 16; font.pixelSize: 12; color: root.onTone } }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (card.ws) Compositor.focusWorkspace(card.ws) }
            }
        }
    }
    Micro { y: 164; text: "WORKSPACES · SCROLL TO PICK"; font.pixelSize: 13; color: Qt.alpha(Theme.ink, 0.7) }
    WheelHandler { onWheel: e => { const w = root.list[root.cur + (e.angleDelta.y > 0 ? -1 : 1)]; if (w) Compositor.focusWorkspace(w); } }
}
