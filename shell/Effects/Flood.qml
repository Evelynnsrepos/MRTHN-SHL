import QtQuick
import qs.Theme

// FLOOD: a solid color sweeps over the parent and holds, the video's full-screen color takeover.
// `level` 0..1 is how much of the parent is covered; flood()/drain() animate it.
Item {
    id: root
    property color color: Theme.palette.blue
    property real level: 0
    property string dir: "up"               // which way the color rises
    function flood(ms) { anim.stop(); anim.to = 1; anim.duration = Theme.dur(ms || 320); anim.easing.type = Easing.OutQuart; anim.start(); }
    function drain(ms) { anim.stop(); anim.to = 0; anim.duration = Theme.dur(ms || 220); anim.easing.type = Easing.InCubic; anim.start(); }
    visible: level > 0
    clip: true
    Rectangle {
        color: root.color
        width: root.dir === "up" || root.dir === "down" ? root.width : root.width * root.level
        height: root.dir === "up" || root.dir === "down" ? root.height * root.level : root.height
        x: root.dir === "left" ? root.width - width : 0
        y: root.dir === "up" ? root.height - height : 0
    }
    // scanlines over the flood, as in the video's flat color frames
    Scanlines { anchors.fill: parent; strength: 0.16; visible: root.level > 0 }
    NumberAnimation { id: anim; target: root; property: "level" }
}
