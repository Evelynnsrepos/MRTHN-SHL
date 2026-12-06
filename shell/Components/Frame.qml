import QtQuick
import qs.Theme

// Hard rectangle with registration squares in the corners, the video's framing motif.
Rectangle {
    id: root
    property color markColor: Theme.main
    property int mark: 6
    color: Theme.bg
    border.width: 0

    Repeater {
        model: 4
        Rectangle {
            required property int index
            width: root.mark; height: root.mark
            color: "transparent"
            border.color: root.markColor
            border.width: 1
            x: (index % 2) ? root.width - width : 0
            y: index > 1 ? root.height - height : 0
        }
    }
}
