import QtQuick
import QtQuick.Layouts
import qs.Theme
import qs.Components

// One dashboard tile: a wide title top left, a small note top right, the content stacked below.
// Tiles slide in one after another when the dashboard opens (`order` sets the delay).
// `look`: box (a framed box), ticks (open, with L corner ticks and a rule under the title) or
// plate (solid, two corners cut off in `cut`, the color behind it).
Rectangle {
    id: root
    property string title: ""
    property string note: ""
    property color noteColor: Theme.main
    property int order: 0
    property bool shown: false
    default property alias content: col.data
    readonly property alias body: col
    property string look: "box"
    property color cut: Theme.main

    color: look === "plate" ? Theme.bg : look === "ticks" ? Qt.alpha(Theme.bg, 0.45) : Qt.alpha(Theme.bg, 0.97)
    border.color: look === "box" ? Qt.alpha(Theme.main, 0.45) : "transparent"
    clip: true
    implicitHeight: col.implicitHeight + (title ? 52 : 28)

    opacity: shown ? 1 : 0
    transform: Translate { y: root.shown ? 0 : 18; Behavior on y { NumberAnimation { duration: Theme.dur(Theme.tSlow); easing.type: Easing.OutCubic } } }
    Behavior on opacity { SequentialAnimation { PauseAnimation { duration: root.shown ? Theme.dur(root.order * Theme.stagger) : 0 } NumberAnimation { duration: Theme.dur(Theme.tBase) } } }

    MouseArea { anchors.fill: parent }       // clicks on a tile never close the dashboard
    // ticks: an L at the top left and bottom right corners; ticks and plate: a rule under the title
    Repeater {
        model: root.look === "ticks" ? [[0, 0, 20, 2], [0, 0, 2, 20], [root.width - 20, root.height - 2, 20, 2], [root.width - 2, root.height - 20, 2, 20]] : []
        Rectangle { required property var modelData; x: modelData[0]; y: modelData[1]; width: modelData[2]; height: modelData[3]; color: Theme.main }
    }
    Rectangle { visible: root.look !== "box" && root.title !== ""; x: 16; y: 36; width: root.width - 32; height: root.look === "plate" ? 2 : 1; color: root.look === "plate" ? Theme.main : Qt.alpha(Theme.main, 0.4) }
    Repeater {      // plate: the top right and bottom left corners cut off (squares turned on the corner, clipped)
        model: root.look === "plate" ? [[root.width, 0], [0, root.height]] : []
        Rectangle { required property var modelData; x: modelData[0] - 17; y: modelData[1] - 17; width: 34; height: 34; rotation: 45; color: root.cut; antialiasing: true }
    }
    Headline {
        id: head
        visible: root.title !== ""
        x: 16; y: 10
        text: root.title
        font.pixelSize: 18
    }
    MText {
        visible: root.note !== ""
        anchors { right: parent.right; rightMargin: 16; baseline: head.baseline }
        width: Math.min(implicitWidth, root.width - head.implicitWidth - 48)
        raw: root.note.toUpperCase(); maxLength: 60
        font.family: Theme.micro; font.pixelSize: 10; font.letterSpacing: 1
        color: root.noteColor
    }
    ColumnLayout {
        id: col
        x: 16; y: root.title ? 42 : 14
        width: root.width - 32
        spacing: 6
    }
}
