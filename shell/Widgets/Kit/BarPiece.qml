import QtQuick
import qs.Frame
import qs.Widgets.Kit

// One of the bar widgets on its own, on the desktop or in the sidebar, as it looks on a 40 px bar.
// Takes the bar looks (option look).
KitBase {
    id: root
    art: Qt.size(Math.max(1, one.width), Math.max(1, one.height)); maxFit: 1.4; clickable: true
    FlatBar { id: bar; frame: root.frame }
    // size is how big the desktop draws the piece, not the widget's own (font) size
    readonly property var piece: { if (!host) return "clock"; if (typeof host.spec === "string") return host.spec; const o = Object.assign({}, host.spec); delete o.size; return o; }
    WidgetHost { id: one; spec: root.piece; edge: bar }
}
