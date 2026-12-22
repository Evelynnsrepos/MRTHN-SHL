import QtQuick
import qs.Theme

// A small registration cross, placed by its middle.
Item {
    property color color: Theme.ink
    property real size: 14
    opacity: 0.55
    Rectangle { x: -parent.size / 2; y: -0.5; width: parent.size; height: 1; color: parent.color }
    Rectangle { x: -0.5; y: -parent.size / 2; width: 1; height: parent.size; color: parent.color }
}
