import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components

// NOTIFICATIONS: the newest few messages (option count, default 4), click one to remove it.
KitBase {
    id: root
    readonly property var items: Notifs.history.slice(0, opt("count", 4))
    title: "NOTIFICATIONS"
    note: Notifs.history.length ? "CLEAR" : "NO TRAFFIC"
    bodyHeight: Math.max(24, col.implicitHeight)
    MouseArea { x: root.width - 70; y: -26; width: 60; height: 20; cursorShape: Qt.PointingHandCursor; onClicked: Notifs.clearAll() }
    Column {
        id: col
        width: parent.width
        spacing: 8
        Repeater {
            model: root.items
            Row {
                required property var modelData
                spacing: 10
                Rectangle { width: 2; height: 30; color: modelData.urgency === 2 ? Theme.alarm : Theme.main }
                Column {
                    MText { width: col.width - 14; raw: (modelData.app + " // " + modelData.summary).toUpperCase(); maxLength: 90; font.pixelSize: 12 }
                    MText { width: col.width - 14; raw: modelData.body; maxLength: 120; font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.5) }
                }
            }
        }
    }
}
