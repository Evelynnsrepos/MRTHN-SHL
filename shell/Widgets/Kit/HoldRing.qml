import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components

// Hold it down until the ring closes and it switches off (or suspends, reboots, logs out, locks:
// style). Letting go early does nothing.
KitBase {
    id: root
    readonly property string action: ["suspend", "reboot", "logout", "lock"].indexOf(opts.style) >= 0 ? opts.style : "shutdown"
    property real held: 0
    readonly property int lit: Math.round(held * 72)
    readonly property color hue: opts.tone || action === "lock" || action === "suspend" ? root.tone : Theme.alarm
    art: Qt.size(280, 280); clickable: true
    NumberAnimation { id: fill; target: root; property: "held"; from: 0; to: 1; duration: 1400; onFinished: { root.held = 0; Session.run(root.action); } }
    Pen {
        width: 280; height: 280; zoom: root.zoom; deps: [root.lit, root.hue, ma.containsMouse]
        pen: g => { g.lineWidth = 5; for (let i = 0; i < 72; i++) { const a = i / 72 * 2 * Math.PI - Math.PI / 2, on = i < root.lit, r = on ? 134 : 122; g.strokeStyle = on ? root.hue : Qt.alpha(Theme.ink, ma.containsMouse ? 0.5 : 0.28); g.beginPath(); g.moveTo(140 + 108 * Math.cos(a), 140 + 108 * Math.sin(a)); g.lineTo(140 + r * Math.cos(a), 140 + r * Math.sin(a)); g.stroke(); } }
    }
    Word { width: 280; y: 104; horizontalAlignment: Text.AlignHCenter; text: "Hold"; font.pixelSize: 42 }
    Micro { width: 280; y: 160; horizontalAlignment: Text.AlignHCenter; text: ({ shutdown: "POWER OFF", suspend: "SUSPEND", reboot: "REBOOT", logout: "LOG OUT", lock: "LOCK" })[root.action]; font.pixelSize: 14; color: root.hue }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPressed: fill.restart(); onReleased: { fill.stop(); root.held = 0; } onCanceled: { fill.stop(); root.held = 0; } onExited: { fill.stop(); root.held = 0; } }
}
