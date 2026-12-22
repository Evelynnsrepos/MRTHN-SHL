import QtQuick
import qs.Theme

// A bar cut into `parts`, filled to `value` (0-1).
Row {
    id: root
    property real value: 0
    property int parts: 6
    property color color: Theme.main
    spacing: 2
    Repeater {
        model: root.parts
        Rectangle {
            required property int index
            width: (root.width - (root.parts - 1) * root.spacing) / root.parts; height: root.height
            color: Qt.alpha(Theme.ink, 0.12)
            Rectangle { width: parent.width * Math.max(0, Math.min(1, root.value * root.parts - parent.index)); height: parent.height; color: root.color }
        }
    }
}
