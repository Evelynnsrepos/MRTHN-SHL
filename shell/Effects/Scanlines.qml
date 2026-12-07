import QtQuick

// Static scanline overlay; put it on top of a panel.
ShaderEffect {
    property real strength: 0.22
    property real spacing: 3
    property size size: Qt.size(width, height)
    fragmentShader: Qt.resolvedUrl("../shaders/scanlines.frag.qsb")
}
