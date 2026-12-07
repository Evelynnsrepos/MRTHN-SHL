import QtQuick
import qs.Widgets
import qs.Theme
import qs.Effects

// The active workspace's name, e.g. "WORK // 03". Sideways on a vertical edge, as in the frame.
// Option: size (font px); default 26 on a band, else fits the edge.
WidgetBase {
    id: root
    readonly property int px: opt("size", edge && edge.band ? 26 : Math.max(11, Math.round(thick * 0.42)))
    implicitWidth: t.implicitWidth; implicitHeight: t.implicitHeight
    Turned {
        id: t; on: root.vertical
        ScrambleText {
            id: wsLabel
            target: root.frame ? root.frame.wsName.toUpperCase() : ""
            maxLength: 40
            font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: root.px
            font.variableAxes: ({ "wdth": 125 })
            color: Theme.main
        }
    }
    Connections {
        target: root.frame
        function onWsChanged() { wsLabel.play(); }
        function onPerfTick() { wsLabel.play(); }
    }
}
