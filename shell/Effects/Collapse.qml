import QtQuick
import qs.Theme

// COLLAPSE: a panel closes the way a window dies: it squeezes to a bright line, the line shrinks
// to its centre, gone. Put it next to `target` (same parent); it scales the target and draws the line.
// run() plays it and emits finished(); reset() puts the target back. Motion off: finishes at once.
// Idea from x-shell's window-close effect (MIT, shinkuan).
Rectangle {
    id: root
    property Item target
    property real sx: 1
    property real sy: 1
    readonly property bool running: seq.running
    signal finished()

    function run() {
        seq.stop();
        if (!Theme.motionOn) { finished(); return; }
        sx = 1; sy = 1;
        seq.start();
    }
    function reset() { seq.stop(); sx = 1; sy = 1; }

    Scale {
        id: sc
        origin.x: root.target ? root.target.width / 2 : 0
        origin.y: root.target ? root.target.height / 2 : 0
        xScale: root.sx; yScale: root.sy
    }
    Component.onCompleted: if (target) target.transform = [sc]

    visible: seq.running
    color: Theme.ink
    opacity: 1 - sy
    x: target ? target.x + target.width * (1 - sx) / 2 : 0
    width: target ? target.width * sx : 0
    height: 2
    y: target ? target.y + target.height / 2 - 1 : 0
    z: 60

    SequentialAnimation {
        id: seq
        NumberAnimation { target: root; property: "sy"; to: 0.004; duration: Theme.dur(Theme.tFast); easing.type: Easing.InQuad }
        NumberAnimation { target: root; property: "sx"; to: 0; duration: Theme.dur(Theme.tFast + 40); easing.type: Easing.InOutQuad }
        ScriptAction { script: root.finished() }
    }
}
