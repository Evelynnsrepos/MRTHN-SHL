import QtQuick
import qs.Theme

// A solid color chip with bold dark text on it.
Rectangle {
    property string text: ""
    property color ink: Theme.bg
    property real size: 11
    implicitWidth: t.implicitWidth + 10; implicitHeight: size + 6
    color: Theme.main
    MText { id: t; anchors.centerIn: parent; raw: parent.text; maxLength: 60; font.pixelSize: parent.size; font.weight: Font.Bold; color: parent.ink }
}
