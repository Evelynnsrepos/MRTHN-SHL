import QtQuick
import qs.Theme

// INTERSTITIAL: one to three frames of a different full-screen pattern between two states,
// the video's hard-cut punctuation. Full intensity only, like every flash.
Item {
    id: root
    property color color: Theme.main
    function flash(kind, frames) {
        if (!Theme.glitchOn) return;
        const kinds = ["dots", "ticks", "checker", "triangles"];
        pat.kind = kind || kinds[Math.floor(Math.random() * kinds.length)];
        pat.seed = Math.random() * 100;
        visible = true;
        timer.interval = Math.round((frames || 2) * 1000 / 60);
        timer.restart();
    }
    anchors.fill: parent
    visible: false
    z: 1000
    Rectangle { anchors.fill: parent; color: root.color }
    Pattern { id: pat; anchors.fill: parent; cell: 14; fg: Theme.bg; bg: "transparent" }
    Timer { id: timer; onTriggered: root.visible = false }
}
