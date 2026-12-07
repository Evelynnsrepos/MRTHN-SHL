import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services
import qs.Effects

// The focused window as a film subtitle: "—title—". Titles are untrusted text (ScrambleText is plain text).
WidgetBase {
    readonly property int maxW: opt("width", vertical ? 400 : 700)
    implicitWidth: t.implicitWidth; implicitHeight: t.implicitHeight
    Turned {
        id: t; on: vertical
        ScrambleText {
            id: subtitle
            width: Math.min(implicitWidth, maxW)
            target: Compositor.focusedTitle ? "—" + Compositor.focusedTitle + "—" : ""
            maxLength: 140
            elide: Text.ElideMiddle
            font.pixelSize: 12
            color: Theme.ink
        }
    }
    Connections { target: frame; function onPerfTick() { subtitle.play(); } }
}
