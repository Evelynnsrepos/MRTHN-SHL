import QtQuick
import qs.Theme

// CUT: a couple of frames of inversion over the parent, for confirm and refuse.
// Adapted from x-shell's ui/Flash.qml (MIT, shinkuan).
Rectangle {
    id: root
    function cut(frames) {
        if (!Theme.glitchOn) return;        // a flash: full intensity only (calm and off never flash)
        visible = true;
        timer.interval = Math.round((frames || 2) * 1000 / 30);
        timer.restart();
    }
    anchors.fill: parent
    color: Theme.ink
    opacity: 0.88
    visible: false
    z: 1000
    Timer { id: timer; onTriggered: root.visible = false }
}
