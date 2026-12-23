import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import "../../Services/palette.js" as PaletteJs

// Your newest messages as a pick-up feed: each step older sits further in and fainter. Click opens
// the history. Option count (default 5).
KitBase {
    id: root
    readonly property var list: Notifs.history.slice(0, Math.max(1, Math.min(8, opt("count", 5))))
    art: Qt.size(400, Math.max(42, list.length * 46 - 4)); clickable: true
    Repeater {
        model: root.list.length
        Rectangle {
            id: row
            required property int index
            readonly property var e: root.list[index] || { app: "", summary: "", urgency: 1 }
            readonly property color hue: e.urgency === 2 ? Theme.alarm : root.opts.tone ? root.tone : PaletteJs.appTone(e.app, root.tone)
            x: index * 20; y: index * 46; width: 400 - x; height: 42; opacity: 1 - index * 0.13
            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0.5; color: Qt.alpha(Theme.bg, 0.94) } GradientStop { position: 1; color: "transparent" } }
            Rectangle { width: 5; height: 42; color: row.hue }
            Word { id: app; x: 16; anchors.verticalCenter: parent.verticalCenter; raw: row.e.app; maxLength: 14; font.pixelSize: 13; color: row.hue }
            Micro { anchors { left: app.right; leftMargin: 10; right: parent.right; verticalCenter: parent.verticalCenter } raw: row.e.summary; maxLength: 80; font.pixelSize: 13 }
        }
    }
    Micro { visible: !root.list.length; y: 12; text: "NOTHING PICKED UP"; font.pixelSize: 14; color: Qt.alpha(Theme.ink, 0.6) }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.panels) root.panels.history.toggle() }
}
