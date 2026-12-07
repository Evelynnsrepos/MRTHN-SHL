import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components

// TELEMETRY // ARCS: segmented arc meters, ticks light up to the value; past `alarm` (default 80) the
// whole arc turns to the alarm color. Option: show (list of cpu, gpu, ram, temp, disk; default cpu, ram, gpu).
KitBase {
    id: root
    readonly property var all: ({ cpu: Sys.cpu, gpu: Sys.gpu, ram: Sys.mem, temp: Sys.temp, disk: Sys.disk })
    readonly property var keys: String(opt("show", "cpu,ram,gpu")).split(",").map(s => s.trim()).filter(k => all[k] !== undefined && all[k] >= 0).slice(0, 4)
    title: "TELEMETRY // ARCS"
    note: "UP " + Sys.uptime + "H"
    bodyHeight: Math.round(width / Math.max(1, keys.length) * 0.9)
    Component.onCompleted: Sys.watching++
    Component.onDestruction: Sys.watching--
    Row {
        anchors.fill: parent
        Repeater {
            model: root.keys
            Item {
                id: cell
                required property string modelData
                readonly property int value: root.all[modelData]
                width: root.bodyItem.width / root.keys.length
                height: root.bodyItem.height
                onValueChanged: arc.requestPaint()
                Canvas {
                    id: arc
                    anchors.fill: parent
                    renderStrategy: Canvas.Cooperative
                    onPaint: {
                        const ctx = getContext("2d"), cx = width / 2, cy = height / 2, r = Math.min(width, height) * 0.42;
                        const v = Math.min(1, cell.value / (cell.modelData === "temp" ? 100 : 100));
                        const hot = cell.value >= root.opt("alarm", 80);
                        ctx.reset();
                        for (let i = 0; i < 30; i++) {
                            const a = Math.PI * 0.8 + i / 29 * Math.PI * 1.4;
                            ctx.strokeStyle = i / 30 < v ? (hot ? Theme.alarm : Theme.main) : Qt.alpha(Theme.ink, 0.2);
                            ctx.lineWidth = 4;
                            ctx.beginPath();
                            ctx.moveTo(cx + Math.cos(a) * r * 0.76, cy + Math.sin(a) * r * 0.76);
                            ctx.lineTo(cx + Math.cos(a) * r, cy + Math.sin(a) * r);
                            ctx.stroke();
                        }
                    }
                }
                Column {
                    anchors.centerIn: parent
                    MText { anchors.horizontalCenter: parent.horizontalCenter; text: String(cell.value); font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: Math.round(cell.height * 0.22); color: Theme.ink }
                    MText { anchors.horizontalCenter: parent.horizontalCenter; text: cell.modelData.toUpperCase(); font.family: Theme.micro; font.pixelSize: 10; color: Theme.main }
                }
            }
        }
    }
}
