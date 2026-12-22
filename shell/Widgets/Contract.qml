import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services
import qs.Components

// One open to-do (Services/Todo.qml) with a tick box and how many are done. Click ticks it, wheel
// shows the others. Option: width (px, default 320). Hidden while there is nothing to do.
WidgetBase {
    id: root
    property int at: 0
    readonly property var list: Todo.open
    readonly property var cur: list.length ? list[Math.min(at, list.length - 1)] : null
    show: !!cur && !vertical
    implicitWidth: row.implicitWidth; implicitHeight: 24
    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10
        Rectangle { width: 12; height: 12; anchors.verticalCenter: parent.verticalCenter; color: ma.containsMouse ? Theme.main : "transparent"; border.color: Theme.main; border.width: 2 }
        MText { anchors.verticalCenter: parent.verticalCenter; text: (Todo.list.length - root.list.length) + "/" + Todo.list.length; font.family: Theme.micro; font.pixelSize: 13; color: Theme.main }
        MText { anchors.verticalCenter: parent.verticalCenter; raw: root.cur ? root.cur.text : ""; maxLength: 120; width: Math.min(implicitWidth, root.opt("width", 320)); font.family: Theme.micro; font.pixelSize: 13 }
    }
    MouseArea {
        id: ma
        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        onClicked: if (root.cur) Todo.toggle(root.cur.i)
        onWheel: e => { const n = root.list.length; if (n) root.at = (Math.min(root.at, n - 1) + (e.angleDelta.y > 0 ? n - 1 : 1)) % n; }
    }
}
