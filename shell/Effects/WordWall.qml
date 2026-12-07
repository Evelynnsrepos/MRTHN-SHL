import QtQuick
import qs.Theme
import qs.Components

// WALL: one word repeated in offset rows to fill the space, tilted, with one row lit and the rest
// dim, the video's repeated-word walls.
Item {
    id: root
    property string word: ""
    property int rows: 5
    property int lit: 2
    property color color: Theme.main
    property color litColor: Theme.accent
    property real size: 120
    property real tilt: -15
    clip: true
    Item {
        anchors.centerIn: parent
        width: root.width * 1.6; height: root.rows * root.size * 0.95
        rotation: root.tilt
        Column {
            Repeater {
                model: root.rows
                MText {
                    required property int index
                    x: -(index * root.size * 0.9) % (root.size * 3)
                    raw: Array(14).fill(root.word).join("_")
                    font.family: Theme.headline; font.pixelSize: root.size; font.weight: Font.Black
                    color: index === root.lit ? root.litColor : root.color
                    opacity: index === root.lit ? 1 : 0.28
                    elide: Text.ElideNone
                    Behavior on color { ColorAnimation { duration: Theme.dur(Theme.tFast) } }
                }
            }
        }
    }
}
