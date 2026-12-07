import QtQuick
import qs.Theme

// ORBIT: concentric rings that grow out of one point, the way the video opens: a dot, a vertical
// hairline through it, then the rings, inner first. Centered on the item.
Item {
    id: root
    property color color: Theme.main
    property color dot: Theme.main
    property int rings: 5
    property real lineWidth: 1.5
    property real progress: 1               // 0..1 over the whole build
    function play(delay, ms) {
        seq.stop();
        if (!Theme.motionOn) { progress = 1; return; }
        progress = 0;
        wait.duration = delay || 0;
        grow.duration = Theme.dur(ms || 900);
        seq.start();
    }
    readonly property real r: Math.min(width, height) / 2
    function part(a, b) { return Math.max(0, Math.min(1, (progress - a) / (b - a))); }
    Rectangle {     // the first point
        anchors.centerIn: parent
        width: 10; height: 10; radius: 5; color: root.dot
        visible: root.progress > 0
    }
    Rectangle {     // hairline that opens it up
        anchors.centerIn: parent
        width: root.lineWidth; height: root.r * 2 * root.part(0.08, 0.3)
        color: root.color
        opacity: 1 - root.part(0.75, 1) * 0.6
    }
    Repeater {
        model: root.rings
        Rectangle {
            required property int index
            readonly property real p: root.part(0.25 + index * 0.1, 0.55 + index * 0.1)
            readonly property real full: root.r * (index + 1) / root.rings
            anchors.centerIn: parent
            width: full * 2; height: full * 2; radius: full
            // starts as an eye (a narrow ellipse) and opens into a circle
            transform: Scale { origin.x: full; origin.y: full; xScale: Math.max(0.04, p); yScale: Math.min(1, 0.4 + p) }
            color: "transparent"
            border.color: root.color; border.width: root.lineWidth
            visible: p > 0
            opacity: 0.35 + 0.65 * (1 - index / root.rings)
        }
    }
    SequentialAnimation {
        id: seq
        PauseAnimation { id: wait }
        NumberAnimation { id: grow; target: root; property: "progress"; to: 1; easing.type: Easing.OutCubic }
    }
}
