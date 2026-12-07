import QtQuick
import QtQuick.Shapes
import qs.Theme
import "../Services/lines.js" as Lines

// CABLE: a smooth harness curve from a junction dot to a hollow port, the video's bezier bundles.
// `split` < 1 gives the trajectory look: solid for the part already travelled, dotted for the rest.
// Points are in the parent's coordinates.
Item {
    id: root
    property real x1; property real y1; property real x2; property real y2
    property real bend: 0.5
    property bool vertical: false
    property color color: Theme.accent
    property real lineWidth: 2
    property real split: 1
    property bool ends: true
    property real progress: 1
    function play(delay, ms) {
        seq.stop();
        if (!Theme.motionOn) { progress = 1; return; }
        progress = 0;
        wait.duration = delay || 0;
        grow.duration = Theme.dur(ms || 520);
        seq.start();
    }
    readonly property var curve: Lines.cable(x1, y1, x2, y2, bend, vertical)
    readonly property var solid: Lines.subCubic(curve, 0, Math.min(progress, split))
    readonly property var dotted: Lines.subCubic(curve, split, Math.max(progress, split))

    Shape {
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.color; strokeWidth: root.lineWidth; fillColor: "transparent"; capStyle: ShapePath.FlatCap
            startX: root.solid[0]; startY: root.solid[1]
            PathCubic { control1X: root.solid[2]; control1Y: root.solid[3]; control2X: root.solid[4]; control2Y: root.solid[5]; x: root.solid[6]; y: root.solid[7] }
        }
        ShapePath {
            strokeColor: root.progress > root.split ? root.color : "transparent"
            strokeWidth: root.lineWidth; fillColor: "transparent"; capStyle: ShapePath.FlatCap
            strokeStyle: ShapePath.DashLine; dashPattern: [1, 5]
            startX: root.dotted[0]; startY: root.dotted[1]
            PathCubic { control1X: root.dotted[2]; control1Y: root.dotted[3]; control2X: root.dotted[4]; control2Y: root.dotted[5]; x: root.dotted[6]; y: root.dotted[7] }
        }
    }
    Rectangle {     // junction dot
        visible: root.ends
        x: root.x1 - 3; y: root.y1 - 3; width: 6; height: 6; radius: 3; color: root.color
    }
    Rectangle {     // port ring, once the cable arrives
        visible: root.ends && root.progress >= 1
        x: root.x2 - 6; y: root.y2 - 6; width: 12; height: 12; radius: 6
        color: "transparent"; border.color: root.color; border.width: root.lineWidth
    }
    SequentialAnimation {
        id: seq
        PauseAnimation { id: wait }
        NumberAnimation { id: grow; target: root; property: "progress"; to: 1; easing.type: Easing.OutCubic }
    }
}
