import QtQuick
import QtQuick.Shapes
import qs.Theme

// A live trace: `values` drawn left to right, newest on the right, scaled to `max` (0 = scale to the
// largest value). No fill, no dots: a line that only means the numbers it was given.
Shape {
    id: root
    property var values: []
    property real max: 100
    property color color: Theme.main
    property real lineWidth: 1.5
    readonly property real peak: max > 0 ? max : Math.max(1, ...values)
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeColor: root.color
        strokeWidth: root.lineWidth
        fillColor: "transparent"
        PathPolyline {
            path: {
                const v = root.values, n = v.length;
                if (n < 2) return [Qt.point(0, root.height), Qt.point(root.width, root.height)];
                return v.map((y, i) => Qt.point(i * root.width / (n - 1), root.height - Math.min(1, y / root.peak) * (root.height - 1)));
            }
        }
    }
}
