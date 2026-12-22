import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services
import qs.Components

// The main shortcuts with the keys they are bound to right now; click one to do it.
WidgetBase {
    id: root
    show: !vertical
    readonly property var list: [["launcher", "Launcher"], ["dashboard", "Dashboard"], ["overview", "Overview"], ["settings", "Settings"]].filter(e => Keybinds.binds[e[0]])
    implicitWidth: row.implicitWidth; implicitHeight: 24
    Row {
        id: row
        spacing: 18
        Repeater {
            model: root.list
            Item {
                id: hint
                required property var modelData
                implicitWidth: r.implicitWidth; implicitHeight: 24
                Row {
                    id: r
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    Rectangle {
                        width: k.implicitWidth + 10; height: 20; radius: 3
                        color: ma.containsMouse ? Theme.main : "transparent"; border.color: ma.containsMouse ? Theme.main : Theme.ink; border.width: 1.5
                        MText { id: k; anchors.centerIn: parent; raw: String(Keybinds.binds[hint.modelData[0]] || "").replace("Mod+", ""); font.weight: Font.Bold; font.pixelSize: 11; color: ma.containsMouse ? Theme.bg : Theme.ink }
                    }
                    MText { anchors.verticalCenter: parent.verticalCenter; text: hint.modelData[1]; font.pixelSize: 13 }
                }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { const p = root.panels ? root.panels[hint.modelData[0]] : null; if (p) p.toggle(); } }
            }
        }
    }
}
