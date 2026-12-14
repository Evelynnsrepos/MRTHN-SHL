import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services
import "../Services/driftwm.js" as DriftJs

// Map of the infinite canvas (driftwm only): every window as a tick box, each monitor's view as a
// bracket, this monitor's view filled. Click a window to focus it, empty canvas to fly the view there.
// Options: width (px, default 200, or the edge length on vertical edges).
WidgetBase {
    id: root
    show: Compositor.canvas
    implicitWidth: vertical ? thick - 10 : opt("width", 200)
    implicitHeight: vertical ? opt("width", 140) : thick - 10
    readonly property var m: DriftJs.mapLayout(Compositor.driftState, width, height)

    Rectangle { anchors.fill: parent; color: "transparent"; border.color: Theme.main; border.width: 1; opacity: 0.35 }

    Repeater {
        model: root.m.views
        Rectangle {
            required property var modelData
            x: modelData.x; y: modelData.y; width: Math.max(2, modelData.w); height: Math.max(2, modelData.h)
            color: modelData.name === root.output ? Qt.rgba(Theme.main.r, Theme.main.g, Theme.main.b, 0.18) : "transparent"
            border.color: Theme.main
            border.width: 1
            opacity: modelData.active ? 1 : 0.5
            Behavior on x { NumberAnimation { duration: Theme.dur(120); easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: Theme.dur(120); easing.type: Easing.OutCubic } }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: m => Compositor.driftRequest({ Camera: root.m.toCanvas(m.x, m.y) })
    }

    Repeater {
        model: root.m.windows
        Rectangle {
            required property var modelData
            x: modelData.x; y: modelData.y; width: Math.max(2, modelData.w); height: Math.max(2, modelData.h)
            color: modelData.focused ? Theme.main : Qt.rgba(Theme.main.r, Theme.main.g, Theme.main.b, 0.45)
            Behavior on x { NumberAnimation { duration: Theme.dur(120); easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: Theme.dur(120); easing.type: Easing.OutCubic } }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Compositor.focusWindow(parent.modelData.id) }
        }
    }
}
