import QtQuick
import qs.Widgets
import qs.Theme
import qs.Components

// A Chip as an edge widget. `brief` is shown on vertical edges, where width is short.
WidgetBase {
    id: root
    property string label: ""
    property string brief: label
    property bool selected: false
    property color tone: Theme.main
    signal clicked()
    signal secondary()
    signal wheel(int dir)
    implicitWidth: chip.implicitWidth; implicitHeight: chip.implicitHeight
    Chip {
        id: chip
        label: root.vertical ? root.brief : root.label
        selected: root.selected
        tone: root.tone
        onClicked: root.clicked()
        onSecondary: root.secondary()
        WheelHandler { onWheel: e => root.wheel(e.angleDelta.y > 0 ? 1 : -1) }
    }
}
