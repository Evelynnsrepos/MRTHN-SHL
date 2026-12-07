import QtQuick
import qs.Theme

// DRAW: a line grows out of one end. Adapted from x-shell's ui/Grow.qml (MIT, shinkuan).
Rectangle {
    id: root
    property string from: "left"            // left | right | top | bottom
    property real progress: 1
    readonly property bool horizontal: from === "left" || from === "right"
    function play(ms) { anim.from = 0; anim.to = 1; anim.duration = Theme.dur(ms || 220); anim.restart(); }
    color: Theme.main
    transform: Scale {
        origin.x: root.from === "right" ? root.width : 0
        origin.y: root.from === "bottom" ? root.height : 0
        xScale: root.horizontal ? root.progress : 1
        yScale: root.horizontal ? 1 : root.progress
    }
    NumberAnimation { id: anim; target: root; property: "progress"; easing.type: Easing.OutCubic }
}
