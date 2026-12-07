import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components

// TELEMETRY // FAN: leader lines fan out from one source dot to circle-cross targets, one per reading.
// The busiest reading's line is lit; past `alarm` (default 90) it turns to the alarm color.
KitBase {
    id: root
    readonly property var rows: [
        { k: "CPU", v: Sys.cpu, u: "%" }, { k: "GPU", v: Sys.gpu, u: "%" }, { k: "RAM", v: Sys.mem, u: "%" },
        { k: "TEMP", v: Sys.temp, u: "°" }, { k: "DISK", v: Sys.disk, u: "%" }
    ].filter(r => r.v >= 0)
    readonly property int hot: rows.reduce((b, r, i) => r.u === "%" && r.v > (rows[b] ? rows[b].v : -1) ? i : b, 0)
    title: "TELEMETRY // FAN"
    note: "LOAD " + Sys.load.toFixed(2)
    bodyHeight: Math.max(120, rows.length * 42)
    Component.onCompleted: Sys.watching++
    Component.onDestruction: Sys.watching--
    onRowsChanged: fan.requestPaint()
    Canvas {
        id: fan
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        onPaint: {
            const ctx = getContext("2d"), h = height, tx = width * 0.62, n = root.rows.length;
            ctx.reset();
            ctx.fillStyle = Theme.main;
            ctx.beginPath(); ctx.arc(8, h / 2, 5, 0, Math.PI * 2); ctx.fill();
            root.rows.forEach((r, i) => {
                const y = n > 1 ? 14 + i * (h - 28) / (n - 1) : h / 2;
                const alarm = r.u === "%" && r.v >= root.opt("alarm", 90);
                ctx.strokeStyle = alarm ? Theme.alarm : i === root.hot ? Theme.main : Theme.ink;
                ctx.lineWidth = 1.5;
                ctx.beginPath(); ctx.moveTo(8, h / 2); ctx.bezierCurveTo(tx * 0.45, h / 2, tx * 0.55, y, tx, y); ctx.stroke();
                ctx.strokeStyle = Theme.ink;
                ctx.beginPath(); ctx.arc(tx, y, 8, 0, Math.PI * 2); ctx.stroke();
                ctx.beginPath(); ctx.moveTo(tx - 12, y); ctx.lineTo(tx + 12, y); ctx.moveTo(tx, y - 12); ctx.lineTo(tx, y + 12); ctx.stroke();
            });
        }
    }
    Repeater {
        model: root.rows
        MText {
            required property var modelData
            required property int index
            x: root.bodyItem.width * 0.62 + 20
            y: (root.rows.length > 1 ? 14 + index * (root.bodyHeight - 28) / (root.rows.length - 1) : root.bodyHeight / 2) - height / 2
            text: modelData.k + " " + modelData.v + modelData.u
            font.pixelSize: 12
            color: index === root.hot ? Theme.main : Theme.ink
        }
    }
}
