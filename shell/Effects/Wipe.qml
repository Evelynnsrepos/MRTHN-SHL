import QtQuick
import qs.Theme

// WIPE: a channel-colored bar travels across; the content is revealed behind it on show()
// and erased behind it on hide(). Clip-only, so it costs nothing once settled.
// Adapted from x-shell's ui/Wipe.qml (MIT, shinkuan).
Item {
    id: root
    default property alias content: inner.data
    property string dir: "right"            // right | left | down | up
    property real progress: 1
    property color barColor: Theme.main
    property bool hiding: false
    readonly property bool horizontal: dir === "right" || dir === "left"
    readonly property bool fromStart: hiding ? (dir === "left" || dir === "up") : (dir === "right" || dir === "down")
    readonly property real span: horizontal ? width : height
    readonly property real barSize: Math.max(6, Math.min(28, span * 0.06))
    signal finished()

    function show(ms) { hiding = false; anim.stop(); anim.from = progress >= 1 ? 0 : progress; anim.to = 1; anim.duration = Theme.dur(ms || 260); anim.easing.type = Easing.OutCubic; anim.start(); }
    function hide(ms) { hiding = true; anim.stop(); anim.from = progress; anim.to = 0; anim.duration = Theme.dur(ms || 180); anim.easing.type = Easing.InCubic; anim.start(); }

    function clear() { anim.stop(); progress = 0; }

    visible: progress > 0

    Item {
        id: clipper
        readonly property real edge: root.span * root.progress
        x: root.horizontal && !root.fromStart ? root.width - edge : 0
        y: !root.horizontal && !root.fromStart ? root.height - edge : 0
        width: root.horizontal ? edge : root.width
        height: root.horizontal ? root.height : edge
        clip: root.progress < 1
        Item { id: inner; x: -clipper.x; y: -clipper.y; width: root.width; height: root.height }
    }

    Rectangle {
        visible: anim.running
        color: root.barColor
        readonly property real at: root.fromStart ? clipper.edge - root.barSize : root.span - clipper.edge
        x: root.horizontal ? Math.max(0, at) : 0
        y: root.horizontal ? 0 : Math.max(0, at)
        width: root.horizontal ? root.barSize : root.width
        height: root.horizontal ? root.height : root.barSize
    }

    NumberAnimation { id: anim; target: root; property: "progress"; onFinished: root.finished() }
}
