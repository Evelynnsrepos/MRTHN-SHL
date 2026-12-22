import QtQuick

// A canvas that stays sharp when its widget is scaled: draws in its own width x height, on `zoom`
// times as many pixels. `pen` gets the context; it runs again when anything in `deps` changes.
Item {
    id: root
    property var pen: g => {}
    property var deps
    property real zoom: 1
    onDepsChanged: c.requestPaint()
    onZoomChanged: c.requestPaint()
    onPenChanged: c.requestPaint()
    Canvas {
        id: c
        readonly property real k: Math.max(0.5, Math.min(4, root.zoom))
        width: root.width * k; height: root.height * k
        scale: 1 / k; transformOrigin: Item.TopLeft
        onWidthChanged: requestPaint(); onHeightChanged: requestPaint(); onVisibleChanged: if (visible) requestPaint()
        onPaint: { const g = getContext("2d"); g.reset(); if (!visible || width < 1) return; g.scale(k, k); root.pen(g); }
    }
}
