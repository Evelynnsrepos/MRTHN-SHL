import QtQuick
import qs.Theme
import qs.Components

// A quick switch: a name over its state, filled while on. `tone` turns it red (lock, recording).
// `inverse`: for a flood of the main color behind it (dark plate when on, dark outline when off).
Rectangle {
    id: root
    property string label: ""
    property string detail: ""
    property bool on: false
    property color tone: Theme.main
    property bool inverse: false
    readonly property color face: inverse ? Theme.bg : tone
    signal clicked()
    implicitHeight: 52
    color: on ? face : inverse ? "transparent" : Qt.alpha(Theme.bg, 0.94)
    border.color: face
    border.width: inverse ? 3 : 1
    MText {
        x: 10; y: 9; width: parent.width - 20
        text: root.label.toUpperCase()
        font.family: Theme.headline; font.weight: Font.ExtraBold; font.pixelSize: 15
        color: root.inverse ? (root.on ? Theme.main : Theme.bg) : root.on ? Theme.bg : Theme.ink
    }
    MText {
        x: 10; y: 30; width: parent.width - 20
        raw: root.detail.toUpperCase(); maxLength: 30
        font.family: Theme.micro; font.pixelSize: 10; font.letterSpacing: 1
        color: root.inverse ? (root.on ? (root.tone === Theme.main ? Theme.main : root.tone) : Theme.bg) : root.on ? Theme.bg : root.tone
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
