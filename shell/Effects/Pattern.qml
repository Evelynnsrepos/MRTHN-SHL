import QtQuick
import qs.Theme

// A flat graphic field from the video: dots, ticks, checker, triangles or dither (shaders/pattern.frag).
ShaderEffect {
    property string kind: "dots"            // dots | ticks | checker | triangles | dither
    property real cell: 12
    property real seed: 0
    property color fg: Theme.ink
    property color bg: "transparent"
    readonly property real kindIndex: ["dots", "ticks", "checker", "triangles", "dither"].indexOf(kind)
    property size size: Qt.size(width, height)
    fragmentShader: Qt.resolvedUrl("../shaders/pattern.frag.qsb")
}
