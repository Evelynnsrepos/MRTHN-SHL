import QtQuick
import qs.Widgets

// Holds one child; on a vertical edge it is turned to read bottom to top (or top to bottom with cw).
Item {
    id: root
    property bool on: false
    property bool cw: false
    default property Item child
    onChildChanged: if (child) { child.parent = root; child.anchors.centerIn = root; }
    implicitWidth: child ? (on ? child.implicitHeight : child.implicitWidth) : 0
    implicitHeight: child ? (on ? child.implicitWidth : child.implicitHeight) : 0
    Binding { target: root.child; property: "rotation"; value: root.on ? (root.cw ? 90 : -90) : 0 }
}
