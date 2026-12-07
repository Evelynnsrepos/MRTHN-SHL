import QtQuick
import qs.Theme
import qs.Components
import "../Services/lines.js" as Lines

// COUNT: a number that arrives digit by digit (2, 24, 247, 2472), the way the video's counters jump.
MText {
    id: root
    property var value: 0                // a number, or a string such as "0.52"
    property int pad: 0
    property real progress: 1
    function play(delay, ms) {
        seq.stop();
        if (!Theme.motionOn) { progress = 1; return; }
        progress = 0;
        wait.duration = delay || 0;
        grow.duration = Theme.dur(ms || 700);
        seq.start();
    }
    raw: Lines.stepDigits(value, progress, pad)
    font.family: Theme.headline
    SequentialAnimation {
        id: seq
        PauseAnimation { id: wait }
        // stepped on purpose: whole digits, never a smooth roll
        NumberAnimation { id: grow; target: root; property: "progress"; to: 1; easing.type: Easing.Linear }
    }
}
