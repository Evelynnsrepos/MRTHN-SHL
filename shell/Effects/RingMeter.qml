import QtQuick
import QtQuick.Shapes
import qs.Theme
import qs.Components

// Segmented arc meter ("BUFFER 26%"). value is 0..1; the arc sweeps to it.
Item {
    id: root
    property real value: 0
    property string label: ""
    property color color: Theme.main
    property real thickness: Math.max(3, width * 0.07)
    property real shown: value
    implicitWidth: 96; implicitHeight: 96

    Behavior on shown { NumberAnimation { duration: Theme.dur(420); easing.type: Easing.OutCubic } }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {   // track
            strokeColor: Qt.alpha(root.color, 0.18); fillColor: "transparent"
            strokeWidth: root.thickness; capStyle: ShapePath.FlatCap
            strokeStyle: ShapePath.DashLine; dashPattern: [1.2, 0.5]
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: (root.width - root.thickness) / 2; radiusY: radiusX
                startAngle: -90; sweepAngle: 360
            }
        }
        ShapePath {   // value
            strokeColor: root.color; fillColor: "transparent"
            strokeWidth: root.thickness; capStyle: ShapePath.FlatCap
            strokeStyle: ShapePath.DashLine; dashPattern: [1.2, 0.5]
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: (root.width - root.thickness) / 2; radiusY: radiusX
                startAngle: -90; sweepAngle: 360 * Math.max(0, Math.min(1, root.shown))
            }
        }
    }

    Column {
        anchors.centerIn: parent
        RollingNumber {
            anchors.horizontalCenter: parent.horizontalCenter
            value: Math.round(root.value * 100)
            digits: 2
            suffix: "%"
            font.family: Theme.headline
            font.weight: Font.Black
            font.pixelSize: root.width * 0.22
            color: root.color
        }
        MText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.label
            font.family: Theme.micro
            font.pixelSize: Math.max(8, root.width * 0.09)
            color: root.color
            visible: text.length > 0
        }
    }
}
