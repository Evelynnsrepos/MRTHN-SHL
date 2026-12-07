import QtQuick
import qs.Theme

// RETICLE: nested rectangles that close in on whatever they frame, the video's targeting lock.
Item {
    id: root
    property color color: Theme.main
    property int rings: 3
    property real gap: 18
    property real lineWidth: 2
    property real progress: 1
    function play(delay, ms) {
        seq.stop();
        if (!Theme.motionOn) { progress = 1; return; }
        progress = 0;
        wait.duration = delay || 0;
        grow.duration = Theme.dur(ms || 380);
        seq.start();
    }
    Repeater {
        model: root.rings
        Rectangle {
            required property int index
            readonly property real out: (index + 1) * root.gap + (1 - root.progress) * 60 * (index + 1)
            x: -out; y: -out; width: root.width + out * 2; height: root.height + out * 2
            color: "transparent"
            border.color: root.color; border.width: root.lineWidth
            opacity: root.progress * (1 - index * 0.25)
        }
    }
    SequentialAnimation {
        id: seq
        PauseAnimation { id: wait }
        NumberAnimation { id: grow; target: root; property: "progress"; to: 1; easing.type: Easing.OutQuart }
    }
}
