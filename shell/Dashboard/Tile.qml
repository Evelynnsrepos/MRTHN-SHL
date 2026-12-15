import QtQuick
import QtQuick.Layouts
import qs.Theme
import qs.Components

// One dashboard tile: a wide title top left, a small note top right, the content stacked below.
// Tiles slide in one after another when the dashboard opens (`order` sets the delay).
Rectangle {
    id: root
    property string title: ""
    property string note: ""
    property color noteColor: Theme.main
    property int order: 0
    property bool shown: false
    default property alias content: col.data
    readonly property alias body: col

    color: Qt.alpha(Theme.bg, 0.97)
    border.color: Qt.alpha(Theme.main, 0.45)
    clip: true
    implicitHeight: col.implicitHeight + (title ? 52 : 28)

    opacity: shown ? 1 : 0
    transform: Translate { y: root.shown ? 0 : 18; Behavior on y { NumberAnimation { duration: Theme.dur(Theme.tSlow); easing.type: Easing.OutCubic } } }
    Behavior on opacity { SequentialAnimation { PauseAnimation { duration: root.shown ? Theme.dur(root.order * Theme.stagger) : 0 } NumberAnimation { duration: Theme.dur(Theme.tBase) } } }

    MouseArea { anchors.fill: parent }       // clicks on a tile never close the dashboard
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
