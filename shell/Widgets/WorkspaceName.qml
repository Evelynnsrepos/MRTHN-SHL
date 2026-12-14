import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// The active workspace's label in the chosen style (screens.wsLabels), e.g. "WORK // 03" or "第三区画". Sideways on a vertical edge, as in the frame.
// Option: size (font px); default 26 on a band, else fits the edge.
WidgetBase {
    id: root
    readonly property int px: opt("size", edge && edge.band ? 26 : Math.max(11, Math.round(thick * 0.42)))
    implicitWidth: t.implicitWidth; implicitHeight: t.implicitHeight
    // the Latin part scrambles in the headline face; the kanji part is set in the bundled kanji face
    readonly property string label: root.frame ? root.frame.wsName.toUpperCase() : ""
    readonly property int cut: { const i = label.search(/[\u3000-\u9fff]/); return i < 0 ? label.length : i; }
    Turned {
        id: t; on: root.vertical
        Row {
            ScrambleText {
                id: wsLabel
                target: root.label.slice(0, root.cut)
                maxLength: 40
                font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: root.px
                font.variableAxes: ({ "wdth": 125 })
                color: Theme.main
            }
            MText {
                visible: root.cut < root.label.length
                y: wsLabel.text ? wsLabel.baselineOffset - baselineOffset : 0
                raw: root.label.slice(root.cut); maxLength: 20
                font.family: Theme.kanji; font.weight: Font.Black; font.pixelSize: Math.round(root.px * 1.05)
                color: Theme.main
            }
        }
    }
    Connections {
        target: root.frame
        function onWsChanged() { wsLabel.play(); }
        function onPerfTick() { wsLabel.play(); }
    }
}
