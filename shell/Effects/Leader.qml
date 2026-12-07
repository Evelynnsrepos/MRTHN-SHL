import QtQuick
import qs.Theme

// LEADER: a hairline drawn from a source point to a target that lands on a circle-cross mark,
// the video's label-to-object line. Points are in the parent's coordinates. A Rectangle rotated
// into place, so it costs nothing to animate.
Item {
    id: root
    property real x1; property real y1; property real x2; property real y2
    property color color: Theme.accent
    property real lineWidth: 1.5
    property bool mark: true
    property real progress: 1
    property bool blank: false
    function play(delay, ms) {
        seq.stop();
        if (!Theme.motionOn) { progress = 1; blank = false; return; }
        progress = 0;
        wait.duration = delay || 0;
        grow.duration = Theme.dur(ms || 420);
        seq.start();
    }
    readonly property real len: Math.hypot(x2 - x1, y2 - y1)
    Rectangle {
        x: root.x1; y: root.y1 - root.lineWidth / 2
        width: root.len * root.progress; height: root.lineWidth
        color: root.color
        antialiasing: true
        transformOrigin: Item.Left
        rotation: Math.atan2(root.y2 - root.y1, root.x2 - root.x1) * 180 / Math.PI
    }
    // the target mark comes on when the line lands: two frames on, one off, then steady
    Item {
        visible: root.mark && root.progress >= 1 && !root.blank
        x: root.x2 - 10; y: root.y2 - 10; width: 20; height: 20
        Rectangle { anchors.fill: parent; radius: 10; color: "transparent"; border.color: root.color; border.width: root.lineWidth }
        Rectangle { anchors.centerIn: parent; width: 28; height: root.lineWidth; color: root.color }
        Rectangle { anchors.centerIn: parent; width: root.lineWidth; height: 28; color: root.color }
    }
    SequentialAnimation {
        id: seq
        PauseAnimation { id: wait }
        NumberAnimation { id: grow; target: root; property: "progress"; to: 1; easing.type: Easing.OutCubic }
        PropertyAction { target: root; property: "blank"; value: false }
        PauseAnimation { duration: 33 }
        PropertyAction { target: root; property: "blank"; value: true }
        PauseAnimation { duration: 17 }
        PropertyAction { target: root; property: "blank"; value: false }
    }
}
