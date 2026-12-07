import QtQuick
import qs.Theme

// ASSEMBLE: skeleton first, content second. On play() it covers `target` with the panel colour,
// sweeps a grey placeholder across it, then lifts away to show the real content. Staggered delays
// make a panel build block by block. Place it in the panel, above the blocks; `target` can sit
// inside that panel; geometry follows the target and its parent (enough for blocks inside a layout).
// Idea from x-shell's panel switches (MIT, shinkuan).
Rectangle {
    id: root
    property Item target
    property int delay: 0
    color: Theme.bg
    border.color: Qt.alpha(Theme.main, 0.35)
    opacity: 0
    visible: opacity > 0
    z: 50
    readonly property point at: {
        if (!target || !parent) return Qt.point(0, 0);
        target.x; target.y; if (target.parent) { target.parent.x; target.parent.y; }   // dependencies
        return target.mapToItem(parent, 0, 0);
    }
    x: at.x; y: at.y
    width: target ? target.width : 0
    height: target ? target.height : 0

    function play() {
        seq.stop();
        if (!target || !Theme.motionOn) { opacity = 0; return; }
        fill.width = 0;
        opacity = 1;
        seq.start();
    }

    Rectangle { id: fill; height: parent.height; color: Qt.alpha(Theme.ink, 0.1) }
    Rectangle {
        visible: fill.width > 0 && fill.width < root.width
        x: fill.width - width; width: 2; height: parent.height
        color: Theme.main
    }
    SequentialAnimation {
        id: seq
        PauseAnimation { duration: Theme.dur(root.delay) }
        NumberAnimation { target: fill; property: "width"; from: 0; to: root.width; duration: Theme.dur(Theme.tFast); easing.type: Easing.OutQuart }
        NumberAnimation { target: root; property: "opacity"; to: 0; duration: Theme.dur(Theme.tBase); easing.type: Easing.InQuad }
    }
}
