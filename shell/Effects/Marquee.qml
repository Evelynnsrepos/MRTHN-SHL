import QtQuick
import qs.Theme
import qs.Components

// MARQUEE: huge condensed caps scrolling sideways in a loop with underscores between repeats,
// the video's breaking-news band. Optional `twin` swaps in halfway through each pass.
Item {
    id: root
    property string text: ""
    property string twin: ""
    property color color: Theme.ink
    property real size: 96
    property int speed: 220                 // pixels per second
    clip: true
    implicitHeight: size * 1.1
    readonly property string unit: text + "_"
    MText { id: probe; raw: root.unit; font.family: Theme.headline; font.pixelSize: root.size; font.weight: Font.Black; visible: false }
    Row {
        id: row
        y: (root.height - height) / 2
        Repeater {
            model: Math.max(2, Math.ceil(root.width / Math.max(1, probe.implicitWidth)) + 1)
            MText {
                required property int index
                raw: (root.twin && index % 2 === 1 ? root.twin : root.text) + "_"
                font: probe.font
                color: root.color
                elide: Text.ElideNone
            }
        }
        NumberAnimation on x {
            running: root.visible && Theme.motionOn && probe.implicitWidth > 0
            loops: Animation.Infinite
            from: 0; to: -probe.implicitWidth * 2
            duration: probe.implicitWidth * 2 / root.speed * 1000
        }
    }
}
