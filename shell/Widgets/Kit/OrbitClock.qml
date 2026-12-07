import QtQuick
import qs.Widgets.Kit
import Quickshell
import qs.Theme
import qs.Components

// ORBIT // CLOCK: three ellipses with a dot each for hours, minutes and seconds around the hero time,
// the date under it with a CJK month twin. Option: seconds (bool, default true) runs the inner dot.
KitBase {
    id: root
    readonly property bool secs: opt("seconds", true)
    title: "ORBIT // CLOCK"
    // ISO week number (Qt's date formats have none)
    note: { const d = new Date(clk.date.getFullYear(), clk.date.getMonth(), clk.date.getDate()); d.setDate(d.getDate() + 3 - (d.getDay() + 6) % 7); const w1 = new Date(d.getFullYear(), 0, 4); return "WK " + String(1 + Math.round(((d - w1) / 86400000 - 3 + (w1.getDay() + 6) % 7) / 7)).padStart(2, "0"); }
    bodyHeight: Math.round(width * 0.5)
    SystemClock { id: clk; precision: root.secs ? SystemClock.Seconds : SystemClock.Minutes }
    readonly property var months: ["一月", "二月", "三月", "四月", "五月", "六月", "七月", "八月", "九月", "十月", "十一月", "十二月"]
    Canvas {
        id: c
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        property var d: clk.date
        onDChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d"), w = width, h = height, cx = w / 2, cy = h / 2;
            ctx.reset();
            ctx.strokeStyle = Qt.alpha(Theme.ink, 0.25); ctx.lineWidth = 1;
            ctx.beginPath(); ctx.moveTo(cx, 0); ctx.lineTo(cx, h); ctx.stroke();
            const t = d, fr = [(t.getHours() % 12 + t.getMinutes() / 60) / 12, (t.getMinutes() + t.getSeconds() / 60) / 60, t.getSeconds() / 60];
            [[0.48, 0.46], [0.37, 0.35], [0.26, 0.24]].forEach((e, k) => {
                const rx = w * e[0], ry = h * e[1];
                ctx.strokeStyle = k === 0 ? Theme.main : Qt.alpha(Theme.ink, 0.25);
                ctx.lineWidth = 1.5;
                ctx.beginPath(); ctx.ellipse(cx - rx, cy - ry, rx * 2, ry * 2); ctx.stroke();
                if (k === 2 && !root.secs) return;
                const a = fr[k] * Math.PI * 2 - Math.PI / 2;
                ctx.fillStyle = k === 2 ? Theme.main : Theme.ink;
                ctx.beginPath(); ctx.arc(cx + Math.cos(a) * rx, cy + Math.sin(a) * ry, 5 - k, 0, Math.PI * 2); ctx.fill();
            });
        }
    }
    Column {
        anchors.centerIn: parent
        MText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clk.date, "hh:mm")
            font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: Math.round(root.bodyHeight * 0.3)
            font.variableAxes: ({ "wdth": 125 })
            color: Theme.ink
        }
        MText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clk.date, "ddd dd MMM").toUpperCase() + " // " + root.months[clk.date.getMonth()]
            font.family: Theme.micro; font.pixelSize: 11
            color: Theme.main
        }
    }
}
