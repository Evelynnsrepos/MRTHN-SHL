import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components

// Your to-dos (todo.txt in the shell's config folder) as contract plates, leaning in from the right.
// Click one to tick it. Option count (default 4).
KitBase {
    id: root
    readonly property var list: Todo.open.slice(0, Math.max(1, Math.min(12, opt("count", 4))))
    readonly property int done: Todo.list.length - Todo.open.length
    art: Qt.size(400, Math.max(40, col.implicitHeight)); lean: opt("lean", -16); clickable: true
    Column {
        id: col
        spacing: 5
        Rectangle {
            width: 400; height: 26; color: root.tone
            Word { x: 12; anchors.verticalCenter: parent.verticalCenter; text: "Contracts"; font.pixelSize: 13; color: root.onTone }
            Micro { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: root.done + "/" + Todo.list.length; font.pixelSize: 14; color: root.onTone }
        }
        Repeater {
            model: root.list.length
            Rectangle {
                id: row
                required property int index
                readonly property var e: root.list[index] || { text: "", i: -1 }
                readonly property color hue: [Theme.accent, root.tone, Theme.ink][index % 3]
                width: 400; height: t.implicitHeight + 18; color: Qt.alpha(Qt.tint(Theme.bg, Qt.alpha(Theme.ink, ma.containsMouse ? 0.14 : 0.04)), 0.88)
                Rectangle { x: 12; y: 12; width: 12; height: 12; color: ma.containsMouse ? row.hue : "transparent"; border.color: row.hue; border.width: 3 }
                Micro { id: t; x: 38; y: 9; width: 350; wrapMode: Text.Wrap; maximumLineCount: 3; raw: row.e.text; maxLength: 160; font.pixelSize: 14; font.capitalization: Font.MixedCase; lineHeight: 1.15 }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Todo.toggle(row.e.i) }
            }
        }
        Rectangle { visible: !root.list.length; width: 400; height: 36; color: Qt.alpha(Theme.bg, 0.85); Micro { x: 12; anchors.verticalCenter: parent.verticalCenter; text: "ALL DONE · TYPE + IN THE LAUNCHER"; font.pixelSize: 14; color: root.tone } }
    }
}
