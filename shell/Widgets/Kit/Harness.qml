import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import "../../Services/sys.js" as SysJs

// SIGNAL // HARNESS: one cable per network interface from a square source to a hollow ring, junction
// dots on the way; the busiest cable is lit and a pulse runs along it while traffic flows.
KitBase {
    id: root
    readonly property var nets: Sys.nets.slice(0, 4)
    property real pulse: 0
    title: "SIGNAL // HARNESS"
    note: nets.length ? String(nets.length).padStart(2, "0") + " LINKS" : "NO LINK"
    bodyHeight: Math.max(110, nets.length * 50)
    Component.onCompleted: Sys.watching++
    Component.onDestruction: Sys.watching--
    onNetsChanged: cables.requestPaint()
    NumberAnimation on pulse { running: Theme.motionOn && root.visible && root.nets.length > 0 && root.nets[0].rx + root.nets[0].tx > 2048; from: 0; to: 1; duration: 1400; loops: Animation.Infinite }
    onPulseChanged: cables.requestPaint()
    function yFor(i) { return nets.length > 1 ? 14 + i * (bodyHeight - 28) / (nets.length - 1) : bodyHeight / 2; }
    Canvas {
        id: cables
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        onPaint: {
            const ctx = getContext("2d"), h = height, ex = width * 0.6, sy = h / 2;
            ctx.reset();
            ctx.fillStyle = Theme.main; ctx.fillRect(0, sy - 7, 14, 14);
            root.nets.forEach((n, i) => {
                const y = root.yFor(i), lit = i === 0 && n.rx + n.tx > 0;
                const pt = t => { const u = 1 - t; return [u*u*u*14 + 3*u*u*t*ex*0.5 + 3*u*t*t*ex*0.5 + t*t*t*ex, u*u*u*sy + 3*u*u*t*sy + 3*u*t*t*y + t*t*t*y]; };
                ctx.strokeStyle = lit ? Theme.main : Qt.alpha(Theme.ink, 0.7); ctx.lineWidth = lit ? 3 : 1.5;
                ctx.beginPath(); ctx.moveTo(14, sy); ctx.bezierCurveTo(ex * 0.5, sy, ex * 0.5, y, ex - 10, y); ctx.stroke();
                ctx.strokeStyle = Theme.ink; ctx.lineWidth = 2;
                ctx.beginPath(); ctx.arc(ex, y, 9, 0, Math.PI * 2); ctx.stroke();
                const j = pt(0.35 + i * 0.08); ctx.fillStyle = Theme.main; ctx.beginPath(); ctx.arc(j[0], j[1], 3, 0, Math.PI * 2); ctx.fill();
                if (lit && root.pulse > 0) { const p = pt(root.pulse); ctx.fillStyle = Theme.ink; ctx.fillRect(p[0] - 3, p[1] - 3, 6, 6); }
            });
        }
    }
    Repeater {
        model: root.nets
        Column {
            required property var modelData
            required property int index
            x: root.bodyItem.width * 0.6 + 18
            y: root.yFor(index) - 12
            MText { raw: modelData.name.toUpperCase(); maxLength: 16; font.pixelSize: 11; color: index === 0 ? Theme.main : Theme.ink }
            MText { text: "↓ " + SysJs.human(modelData.rx) + "  ↑ " + SysJs.human(modelData.tx); font.family: Theme.micro; font.pixelSize: 9; color: Theme.main }
        }
    }
}
