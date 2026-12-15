import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import "../../Services/sys.js" as SysJs

// GRAPH: the last minute of one reading as a stepped trace over a grid, the value now in big digits.
// style: cpu (unset), ram, gpu or net (download).
KitBase {
    id: root
    readonly property string source: opt("style", "cpu")
    readonly property var hist: source === "ram" ? Sys.memHist : source === "gpu" ? Sys.gpuHist : source === "net" ? Sys.netHist : Sys.cpuHist
    readonly property bool net: source === "net"
    readonly property real peak: net ? Math.max(1, ...hist) : 100
    readonly property real last: hist.length ? hist[hist.length - 1] : 0
    title: "GRAPH // " + ({ cpu: "CPU 处理器", ram: "RAM 内存", gpu: "GPU 显卡", net: "NET ↓ 网络" })[source]
    note: net ? "PEAK " + SysJs.human(peak) + "/S" : "60 S"
    bodyHeight: 150
    Component.onCompleted: Sys.watching++
    Component.onDestruction: Sys.watching--

    MText {
        anchors { right: parent.right; top: parent.top }
        raw: root.net ? SysJs.human(root.last) + "/S" : Math.round(root.last) + "%"
        maxLength: 16
        font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 34; color: Theme.ink
    }
    Canvas {
        anchors.fill: parent
        property var h: root.hist
        property color c: Theme.main
        property color g: Qt.alpha(Theme.ink, 0.12)
        onHChanged: requestPaint(); onCChanged: requestPaint(); onWidthChanged: requestPaint()
        onPaint: {
            const x = getContext("2d"); x.reset();
            x.strokeStyle = g; x.lineWidth = 1; x.beginPath();
            for (let i = 1; i < 4; i++) { const y = Math.round(height * i / 4) + 0.5; x.moveTo(0, y); x.lineTo(width, y); }
            for (let i = 0; i <= 12; i++) { const gx = Math.round(width * i / 12) + 0.5; x.moveTo(gx, height - 4); x.lineTo(gx, height); }
            x.stroke();
            if (h.length < 2) return;
            const step = width / 59, y = v => height - 2 - Math.min(1, v / root.peak) * (height - 8);
            const x0 = width - (h.length - 1) * step;
            x.beginPath(); x.moveTo(x0, height);
            h.forEach((v, i) => { x.lineTo(x0 + i * step, y(v)); x.lineTo(x0 + (i + 1) * step, y(v)); });
            x.lineTo(width, height); x.closePath();
            x.fillStyle = Qt.alpha(c, 0.15); x.fill();
            x.beginPath();
            h.forEach((v, i) => { if (i === 0) x.moveTo(x0, y(v)); else x.lineTo(x0 + i * step, y(h[i - 1])); x.lineTo(x0 + i * step, y(v)); });
            x.strokeStyle = c; x.lineWidth = 2; x.stroke();
        }
    }
}
