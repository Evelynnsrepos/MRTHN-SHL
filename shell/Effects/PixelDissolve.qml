import QtQuick
import qs.Theme

// Wrap any content: show()/hide() dissolve it through pixel blocks.
// The shader layer only exists while animating, so an idle panel costs nothing extra.
Item {
    id: root
    property real progress: 1
    property int block: 10
    property color edge: Theme.main
    property int duration: 280

    function show() { anim.from = progress; anim.to = 1; anim.restart(); }
    function hide() { anim.from = progress; anim.to = 0; anim.restart(); }
    function replay() { progress = 0; show(); }

    visible: progress > 0
    layer.enabled: progress < 1
    layer.effect: ShaderEffect {
        property real progress: root.progress
        property real block: root.block
        property size size: Qt.size(root.width, root.height)
        property color edge: root.edge
        fragmentShader: Qt.resolvedUrl("../shaders/dissolve.frag.qsb")
    }

    NumberAnimation {
        id: anim
        target: root; property: "progress"
        duration: Theme.dur(root.duration)
        easing.type: Easing.Linear
    }
}
