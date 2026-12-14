import QtQuick
import qs.Widgets
import qs.Theme
import qs.Components
import qs.Services

// Workspace squares: filled = active (and longer), dot = has windows, red outline = urgent. Click to go there.
// With a numbered label style (screens.wsLabels) each square carries its number instead of the dot.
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
                readonly property string glyph: Config.wsShort(modelData.idx)
                readonly property int base: glyph ? 20 : 16
                readonly property int len: modelData.isActive ? base + 14 : base
                width: root.vertical ? base : len
                height: root.vertical ? len : base
                color: modelData.isActive ? Theme.main : "transparent"
                border.color: modelData.isUrgent ? Theme.alarm : Theme.main
                border.width: 1
                Behavior on height { NumberAnimation { duration: Theme.dur(160); easing.type: Easing.OutCubic } }
                Behavior on width { NumberAnimation { duration: Theme.dur(160); easing.type: Easing.OutCubic } }
                Rectangle { visible: !parent.glyph && !parent.modelData.isActive && parent.modelData.isOccupied; anchors { fill: parent; margins: 4 } color: Theme.main }
                MText {
                    visible: !!parent.glyph
                    anchors.centerIn: parent
                    text: parent.glyph
                    font.family: Config.wsKanji ? Theme.kanji : Theme.micro; font.pixelSize: 12
                    color: parent.modelData.isActive ? Theme.bg : parent.modelData.isOccupied ? Theme.main : Qt.alpha(Theme.main, 0.45)
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Compositor.focusWorkspace(parent.modelData) }
            }
        }
    }
}
