import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell.Services.Pipewire

// Which app plays into which output, as cables. Click an output to make it the main one, an app to
// mute it.
KitBase {
    id: root
    readonly property var apps: Audio.streams.slice(0, 6)
    readonly property var outs: Audio.sinks.slice(0, 6)
    readonly property int rows: Math.max(1, apps.length, outs.length)
    readonly property var links: Pipewire.linkGroups.values.map(l => [apps.indexOf(l.source), outs.indexOf(l.target)]).filter(l => l[0] >= 0 && l[1] >= 0)
    readonly property var hues: [root.tone, Theme.accent, Theme.ink]
    function rowY(i) { return 24 + i * 58; }
    art: Qt.size(440, rows * 58); clickable: true
    PwObjectTracker { objects: root.apps.concat(root.outs) }
    Pen {
        width: 440; height: root.rows * 58; zoom: root.zoom; deps: [root.links, root.hues]
        pen: g => root.links.forEach(l => {
            const a = root.rowY(l[0]), b = root.rowY(l[1]), n = root.apps[l[0]];
            g.strokeStyle = n && n.audio && n.audio.muted ? Qt.alpha(Theme.ink, 0.25) : root.hues[l[0] % 3]; g.lineWidth = 3 + 6 * (n && n.audio ? Math.min(1, n.audio.volume) : 0);
            g.beginPath(); g.moveTo(140, a); g.bezierCurveTo(220, a, 220, b, 300, b); g.stroke();
        })
    }
    Repeater {
        model: root.apps.length
        Item {
            id: app
            required property int index
            readonly property var n: root.apps[index]
            y: root.rowY(index)
            Word { width: 122; y: -10; horizontalAlignment: Text.AlignRight; raw: Audio.nodeName(app.n); maxLength: 24; font.pixelSize: 15; opacity: app.n && app.n.audio && app.n.audio.muted ? 0.4 : 1 }
            Rectangle { x: 133; y: -7; width: 14; height: 14; radius: 7; color: root.hues[app.index % 3] }
            MouseArea { y: -20; width: 150; height: 40; cursorShape: Qt.PointingHandCursor; onClicked: if (app.n && app.n.audio) app.n.audio.muted = !app.n.audio.muted }
        }
    }
    Repeater {
        model: root.outs.length
        Item {
            id: out
            required property int index
            readonly property var n: root.outs[index]
            readonly property bool main: n === Audio.sink
            x: 300; y: root.rowY(index)
            Rectangle { y: -11; width: 22; height: 22; radius: 11; color: out.main ? root.tone : Theme.bg; border.color: Theme.ink; border.width: 3 }
            Micro { x: 32; y: -8; width: 108; raw: Audio.nodeName(out.n); maxLength: 30; font.pixelSize: 12; color: out.main ? root.tone : Theme.ink }
            MouseArea { y: -20; width: 140; height: 40; cursorShape: Qt.PointingHandCursor; onClicked: Audio.useSink(out.n) }
        }
    }
    Micro { visible: !root.apps.length; y: 16; text: root.outs.length ? "NOTHING PLUGGED IN" : "NO SOUND SYSTEM"; font.pixelSize: 14; color: Qt.alpha(Theme.ink, 0.6) }
}
