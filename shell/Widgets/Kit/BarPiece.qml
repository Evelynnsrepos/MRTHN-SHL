import QtQuick
import qs.Frame
import qs.Widgets.Kit

// One of the bar widgets on its own, on the desktop or in the sidebar, as it looks on a 40 px bar.
// Takes the bar looks (option look).
KitBase {
    id: root
    art: Qt.size(Math.max(1, one.width), Math.max(1, one.height)); maxFit: 1.4; clickable: true
    FlatBar { id: bar; frame: root.frame }
    WidgetHost { id: one; spec: root.host ? root.host.spec : "clock"; edge: bar }
}
