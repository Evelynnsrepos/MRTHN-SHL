import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services

// Small audio visualizer for a bar: hard columns from cava. Options: width (px, default 160 or the
// edge length on vertical edges), bars (count shown, default all). Flat when silent. Resting the pointer
// on it opens the media card.
WidgetBase {
    id: root
    readonly property var v: Cava.values
    readonly property int n: Math.min(opt("bars", Cava.bars), Cava.bars)
    implicitWidth: vertical ? thick - 10 : opt("width", 160)
    implicitHeight: vertical ? opt("width", 120) : thick - 10
    Component.onCompleted: Cava.watching++
    Component.onDestruction: Cava.watching--
    MediaPop { side: root.edge ? root.edge.which : "top"; edge: root.edge }
    Grid {
        anchors.fill: parent
        rows: root.vertical ? root.n : 1
        columns: root.vertical ? 1 : root.n
        spacing: 1
        Repeater {
            model: root.n
            Item {
                required property int index
                readonly property real val: root.v[Math.floor(index * Cava.bars / root.n)] || 0
                width: root.vertical ? root.width : (root.width - root.n + 1) / root.n
                height: root.vertical ? (root.height - root.n + 1) / root.n : root.height
                Rectangle {
                    // mirrored around the middle of the bar
                    readonly property real len: Math.max(1, parent.val * (root.vertical ? parent.width : parent.height))
                    width: root.vertical ? len : parent.width
                    height: root.vertical ? parent.height : len
                    x: root.vertical ? (parent.width - len) / 2 : 0
                    y: root.vertical ? 0 : (parent.height - len) / 2
                    color: parent.index % 9 === 4 ? Theme.ink : Theme.main
                }
            }
        }
    }
}
