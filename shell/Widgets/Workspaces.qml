import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services

// Workspace squares: filled = active (and longer), dot = has windows, red outline = urgent. Click to go there.
WidgetBase {
    id: root
    implicitWidth: g.implicitWidth; implicitHeight: g.implicitHeight
    Grid {
        id: g
        rows: root.vertical ? 0 : 1
        columns: root.vertical ? 1 : 0
        spacing: 8
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        Repeater {
            model: root.frame ? root.frame.workspaces : []
            Rectangle {
                required property var modelData
                readonly property int len: modelData.isActive ? 30 : 16
                width: root.vertical ? 16 : len
                height: root.vertical ? len : 16
                color: modelData.isActive ? Theme.main : "transparent"
                border.color: modelData.isUrgent ? Theme.alarm : Theme.main
                border.width: 1
                Behavior on height { NumberAnimation { duration: Theme.dur(160); easing.type: Easing.OutCubic } }
                Behavior on width { NumberAnimation { duration: Theme.dur(160); easing.type: Easing.OutCubic } }
                Rectangle { visible: !parent.modelData.isActive && parent.modelData.isOccupied; anchors { fill: parent; margins: 4 } color: Theme.main }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Compositor.focusWorkspace(parent.modelData) }
            }
        }
    }
}
