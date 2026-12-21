import QtQuick
import qs.Services

// Scroll over a workspace indicator to step through that monitor's workspaces: down/right = next,
// up/left = previous, stopping at the ends. Touchpads send small steps, so they add up to one notch
// (120) per switch; after a switch the wheel rests 150 ms, so a fast spin (or a doubled event)
// doesn't fly past. Clicks pass through to the indicator.
MouseArea {
    property var list: []
    property int pending: -1             // where the last scroll went, until niri reports it
    property real acc: 0
    property real last: 0
    acceptedButtons: Qt.NoButton
    Timer { id: settle; interval: 400; onTriggered: parent.pending = -1 }
    onWheel: wheel => {
        if (Date.now() - last < 150) { acc = 0; return; }
        acc += wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : -wheel.angleDelta.x;
        if (Math.abs(acc) < 120 || !list.length) return;
        const dir = acc > 0 ? -1 : 1;
        acc = 0;
        const from = pending >= 0 ? pending : Math.max(0, list.findIndex(w => w.isActive));
        const to = Math.max(0, Math.min(list.length - 1, from + dir));
        if (to === from) return;
        pending = to; settle.restart(); last = Date.now();
        Compositor.focusWorkspace(list[to]);
    }
}
