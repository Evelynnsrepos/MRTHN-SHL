import QtQuick
import qs.Theme

// MARKS: a sparse lattice of small plus marks (or dots) over a flat field, as in the video's
// colour frames. Painted once per size or colour change.
Canvas {
    id: root
    property color color: Theme.ink
    property real pitch: 110
    property string kind: "plus"            // plus | dot
    property real arm: 6
    opacity: 0.22
    renderStrategy: Canvas.Cooperative
    onColorChanged: requestPaint()
    onVisibleChanged: if (visible) requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        ctx.fillStyle = color;
        const ox = (width % pitch) / 2, oy = (height % pitch) / 2;
        for (let x = ox; x <= width; x += pitch)
            for (let y = oy; y <= height; y += pitch) {
                if (kind === "dot") { ctx.fillRect(Math.round(x) - 1, Math.round(y) - 1, 2, 2); continue; }
                ctx.fillRect(Math.round(x - arm), Math.round(y), arm * 2 + 1, 1);
                ctx.fillRect(Math.round(x), Math.round(y - arm), 1, arm * 2 + 1);
            }
    }
}
