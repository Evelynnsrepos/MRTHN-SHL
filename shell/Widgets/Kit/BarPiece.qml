import QtQuick
import qs.Frame
import qs.Widgets.Kit

// One of the bar widgets on its own, on the desktop or in the sidebar, as it looks on a 40 px bar.
// Takes the bar looks (option look).
KitBase {
    id: root
    art: Qt.size(Math.max(1, one.width), Math.max(1, one.height)); maxFit: 1.4; clickable: true
    QtObject {      // the bar it thinks it is on
        id: bar
        readonly property bool vertical: false
        readonly property bool band: false
        readonly property int size: 40
        readonly property string which: "top"
        readonly property string look: "plain"
        readonly property var spec: ({})
        readonly property var frame: root.frame
        property int holds: 0
    }
    WidgetHost { id: one; spec: root.host ? root.host.spec : "clock"; edge: bar }
}
