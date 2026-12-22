import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components

// Volume filling a checkerboard. Scroll changes it, click mutes.
KitBase {
    id: root
    readonly property int v: Math.round(Audio.volume * 100)
    readonly property bool off: Audio.muted || !Audio.ready
    art: Qt.size(400, 200); clickable: true
    Pen {
        width: 400; height: 200; zoom: root.zoom; deps: [root.v, root.off, root.tone, Theme.accent]
        pen: g => { for (let x = 0; x < 20; x++) for (let y = x % 2; y < 10; y += 2) { const on = !root.off && x < root.v / 5; g.fillStyle = on ? (x > 16 ? Theme.accent : root.tone) : Qt.alpha(root.tone, 0.16); g.fillRect(x * 20, y * 20, 20, 20); } }
    }
    Rectangle { anchors.centerIn: parent; width: num.implicitWidth + 24; height: 84; color: Theme.bg; Word { id: num; anchors.centerIn: parent; text: root.off ? "OFF" : root.v; font.pixelSize: 62; color: root.off ? Theme.alarm : Theme.ink } }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Audio.toggleMute(); onWheel: e => Audio.step(e.angleDelta.y > 0 ? 0.05 : -0.05) }
}
