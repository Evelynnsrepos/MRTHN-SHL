import QtQuick
import qs.Theme

// Wrap content; hit() plays a ~100 ms slice/RGB-split burst. Disabled unless intensity is "full".
Item {
    id: root
    property real amount: 0
    property real seed: 0

    function hit() {
        if (!Theme.glitchOn) return;
        seed = Math.random();
        burst.restart();
    }

    layer.enabled: amount > 0
    layer.effect: ShaderEffect {
        property real amount: root.amount
        property real seed: root.seed
        property size size: Qt.size(root.width, root.height)
        fragmentShader: Qt.resolvedUrl("../shaders/glitch.frag.qsb")
    }

    SequentialAnimation {
        id: burst
        PropertyAction { target: root; property: "amount"; value: 1 }
        PauseAnimation { duration: 33 }
        ScriptAction { script: root.seed = Math.random() }
        PropertyAction { target: root; property: "amount"; value: 0.55 }
        PauseAnimation { duration: 50 }
        PropertyAction { target: root; property: "amount"; value: 0 }
    }
}
