import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Widgets.Kit

// The sidebar: a column of field-kit widgets on the left or right. mode "pinned" reserves its space
// like a bar; "slide" stays hidden until toggled (ipc `sidebar`) or the pointer touches that screen
// edge, and closes when the pointer leaves; "off" draws nothing.
Scope {
    id: root
    required property var frame
    readonly property var spec: frame.profile.sidebar
    readonly property bool pinned: spec.mode === "pinned"
    readonly property bool slide: spec.mode === "slide"
    readonly property bool right: spec.side !== "left"
    property bool open: false
    readonly property bool shown: pinned || open
    function toggle() { if (slide) open = !open; }

    PanelWindow {
        id: win
        screen: root.frame.screen
        visible: root.spec.mode !== "off" && (root.shown || Math.abs(body.x) < root.spec.width - 1)
        anchors { top: true; bottom: true; left: !root.right; right: root.right }
        implicitWidth: root.spec.width
        exclusionMode: root.pinned ? ExclusionMode.Auto : ExclusionMode.Normal
        exclusiveZone: root.pinned ? root.spec.width : 0
        color: "transparent"
        WlrLayershell.namespace: "mrthn-sidebar"
        WlrLayershell.layer: root.pinned ? WlrLayer.Top : WlrLayer.Overlay

        HoverHandler {
            enabled: root.slide
            onHoveredChanged: if (hovered) leave.stop(); else if (root.open) leave.restart()
        }
        Timer { id: leave; interval: Config.timings.autohide; onTriggered: root.open = false }

        Rectangle {
            id: body
            readonly property real restX: root.shown ? 0 : (root.right ? root.spec.width : -root.spec.width)
            width: parent.width; height: parent.height
            x: restX
            Behavior on x { NumberAnimation { duration: Theme.dur(Theme.tSlow); easing.type: Easing.OutCubic } }
            color: Qt.alpha(Theme.bg, 0.94)
            Rectangle { width: 1; height: parent.height; x: root.right ? 0 : parent.width - 1; color: Qt.alpha(Theme.main, 0.35) }

            Flickable {
                anchors { fill: parent; margins: 16 }
                contentHeight: col.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: col
                    width: parent.width
                    spacing: 14
                    Repeater {
                        model: root.spec.widgets
                        KitHost { required property var modelData; spec: modelData; frame: root.frame; cardWidth: col.width }
                    }
                }
            }
        }
    }

    // slide mode: a 2 px strip on the screen edge opens it on touch
    PanelWindow {
        screen: root.frame.screen
        visible: root.slide && !root.open
        anchors { top: true; bottom: true; left: !root.right; right: root.right }
        implicitWidth: 2
        exclusionMode: ExclusionMode.Normal
        color: "transparent"
        WlrLayershell.namespace: "mrthn-sidebar-edge"
        WlrLayershell.layer: WlrLayer.Overlay
        HoverHandler { onHoveredChanged: if (hovered) { root.open = true; leave.restart(); } }
    }
}
