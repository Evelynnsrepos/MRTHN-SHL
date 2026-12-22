import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services
import qs.Effects

// Status codes: shell, monitor, refresh rate, compositor. Scrambles in on start.
WidgetBase {
    implicitWidth: t.implicitWidth; implicitHeight: t.implicitHeight
    Turned {
        id: t; on: vertical; cw: topDown
        ScrambleText {
            id: codes
            target: "MRTHN.SHL // " + output + (Compositor.refreshHz[output] ? " // " + Math.round(Compositor.refreshHz[output]) + "HZ" : "") + " // " + Compositor.kind.toUpperCase()
            font.family: Theme.micro; font.pixelSize: 11
            color: Theme.main
            Component.onCompleted: play()
        }
    }
    Connections { target: frame; function onPerfTick() { codes.play(); } }
}
