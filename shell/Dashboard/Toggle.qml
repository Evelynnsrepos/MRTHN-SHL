import QtQuick
import qs.Theme
import qs.Components

// A quick switch: a name over its state, filled while on. `tone` turns it red (lock, recording).
Rectangle {
    id: root
    property string label: ""
    property string detail: ""
    property bool on: false
    property color tone: Theme.main
    signal clicked()
    implicitHeight: 52
    color: on ? tone : Qt.alpha(Theme.bg, 0.94)
    border.color: tone
    MText {
        x: 10; y: 9; width: parent.width - 20
        text: root.label.toUpperCase()
        font.family: Theme.headline; font.weight: Font.ExtraBold; font.pixelSize: 15
        color: root.on ? Theme.bg : Theme.ink
    }
    MText {
        x: 10; y: 30; width: parent.width - 20
        raw: root.detail.toUpperCase(); maxLength: 30
        font.family: Theme.micro; font.pixelSize: 10; font.letterSpacing: 1
        color: root.on ? Theme.bg : root.tone
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
