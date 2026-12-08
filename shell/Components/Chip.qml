import QtQuick
import qs.Theme

// Hard-edged toggle/button. Selected = filled with the channel color.
Rectangle {
    id: root
    property string label: ""
    property bool selected: false
    property color tone: Theme.main
    signal clicked()
    signal secondary()      // right click (opens the matching panel where there is one)

    implicitWidth: txt.implicitWidth + 18
    implicitHeight: 24
    color: selected ? tone : "transparent"
    border.color: tone
    border.width: 1

    MText {
        id: txt
        anchors.centerIn: parent
        text: root.label
        font.family: Theme.micro
        font.pixelSize: 11
        color: root.selected ? Theme.bg : root.tone
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => e.button === Qt.RightButton ? root.secondary() : root.clicked()
    }
}
