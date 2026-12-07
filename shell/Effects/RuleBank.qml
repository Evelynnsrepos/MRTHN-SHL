import QtQuick
import qs.Theme
import "../Services/lines.js" as Lines

// RULES: a stack of hairlines with ragged ends, the video's background texture behind the main
// object. Rows draw on one after another from `from` (left or right).
Item {
    id: root
    property int rows: 8
    property int seed: 1
    property real pitch: 22
    property real lineWidth: 2
    property color color: Theme.main
    property string from: "left"
    property real progress: 1
    function play(delay, ms) {
        seq.stop();
        if (!Theme.motionOn) { progress = 1; return; }
        progress = 0;
        wait.duration = delay || 0;
        grow.duration = Theme.dur(ms || 600);
        seq.start();
    }
    readonly property var lengths: Lines.ragged(rows, seed)
    implicitHeight: (rows - 1) * pitch + lineWidth
    Repeater {
        model: root.rows
        Rectangle {
            required property int index
            y: index * root.pitch
            height: root.lineWidth
            width: root.width * root.lengths[index] * Lines.stagger(root.progress, index, root.rows, 4)
            x: root.from === "right" ? root.width - width : 0
            color: root.color
        }
    }
    SequentialAnimation {
        id: seq
        PauseAnimation { id: wait }
        NumberAnimation { id: grow; target: root; property: "progress"; to: 1; easing.type: Easing.OutCubic }
    }
}
