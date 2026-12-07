import QtQuick
import qs.Theme

// DEFRAG: a ring of short radial bars of uneven length, some lit, turning; `solid` 0..1 fills it
// into a fat donut, the video's ring that resolves into one shape. Painted once, rotated for free.
Item {
    id: root
    property color color: Theme.ink
    property color lit: Theme.main
    property color lit2: Theme.accent
    property int bars: 180
    property real inner: 0.62               // inner radius, as a share of the outer one
    property real solid: 0
    property bool spinning: visible && Theme.motionOn
    implicitWidth: 360; implicitHeight: 360
    Canvas {
        id: bars
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        opacity: 1 - root.solid
        onWidthChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d"), r = width / 2;
            ctx.reset();
            ctx.translate(r, r);
            let s = 7;
            for (let i = 0; i < root.bars; i++) {
                s = (s * 16807) % 2147483647;
                const v = (s % 1000) / 1000;
                const a = i / root.bars * Math.PI * 2;
                const r0 = r * root.inner + r * (1 - root.inner) * 0.15 * v;
                const r1 = r0 + r * (1 - root.inner) * (0.25 + 0.75 * ((s >> 10) % 1000) / 1000);
                ctx.strokeStyle = v > 0.92 ? root.lit : v > 0.86 ? root.lit2 : root.color;
                ctx.lineWidth = v > 0.8 ? 4 : 2;
                ctx.beginPath();
                ctx.moveTo(Math.cos(a) * r0, Math.sin(a) * r0);
                ctx.lineTo(Math.cos(a) * r1, Math.sin(a) * r1);
                ctx.stroke();
            }
        }
        RotationAnimation on rotation { running: root.spinning; loops: Animation.Infinite; from: 0; to: 360; duration: 14000 }
    }
    Connections { target: Theme; function onMainChanged() { bars.requestPaint(); } function onInkChanged() { bars.requestPaint(); } }
    Rectangle {         // the donut it resolves into
        anchors.centerIn: parent
        width: root.width * (0.7 + 0.3 * root.solid); height: width; radius: width / 2
        color: "transparent"
        border.color: root.lit; border.width: width / 2 * (1 - root.inner)
        opacity: root.solid
    }
}
