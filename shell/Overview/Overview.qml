import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// Workspace overview as an orbit map of the focused monitor: the monitor is the core, each
// workspace a planet on its own ring, and the selected workspace's windows stand as labelled
// blocks beside it. ↑↓ pick a workspace, → / Tab step into its windows, Enter jumps, Esc closes.
PanelWindow {
    id: root
    property bool open: false
    property int wsIndex: 0
    property int winIndex: -1               // -1 = the workspace itself is selected
    property real draw: 0

    readonly property string output: Compositor.focusedOutput
    readonly property var workspaces: Compositor.workspacesFor(output)
    readonly property var ws: workspaces[wsIndex] || null
    readonly property var windows: ws ? Compositor.windowsFor(ws.id) : []

    screen: Quickshell.screens.find(s => s.name === output) || Quickshell.screens[0]
    visible: open || draw > 0
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "mrthn-overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function toggle() { open = !open; }
    function jump() {
        if (winIndex >= 0 && windows[winIndex]) Compositor.focusWindow(windows[winIndex].id);
        else if (ws) Compositor.focusWorkspace(ws);
        cut.cut(2);
        open = false;
    }

    onOpenChanged: {
        if (open) {
            const i = workspaces.findIndex(w => w.isActive);
            wsIndex = Math.max(0, i); winIndex = -1;
            anim.to = 1; anim.duration = Theme.dur(420); anim.restart();
            title.play(); keys.forceActiveFocus();
        } else { anim.to = 0; anim.duration = Theme.dur(200); anim.restart(); }
    }
    onWsIndexChanged: { winIndex = -1; wsName.play(); }
    NumberAnimation { id: anim; target: root; property: "draw"; easing.type: Easing.OutCubic }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.bg, 0.93 * root.draw)
        MouseArea { anchors.fill: parent; onClicked: root.open = false }
    }
    Scanlines { anchors.fill: parent; strength: 0.12; opacity: root.draw }

    Item {
        id: keys
        anchors.fill: parent
        focus: root.open
        Keys.onEscapePressed: root.open = false
        Keys.onUpPressed: root.wsIndex = Math.max(0, root.wsIndex - 1)
        Keys.onDownPressed: root.wsIndex = Math.min(root.workspaces.length - 1, root.wsIndex + 1)
        Keys.onRightPressed: if (root.windows.length) root.winIndex = Math.min(root.windows.length - 1, root.winIndex + 1)
        Keys.onLeftPressed: root.winIndex = Math.max(-1, root.winIndex - 1)
        Keys.onTabPressed: if (root.windows.length) root.winIndex = (root.winIndex + 1) % root.windows.length
        Keys.onReturnPressed: root.jump()
        Keys.onEnterPressed: root.jump()
    }

    // the orbit map
    Item {
        id: map
        readonly property real cx: root.width * 0.36
        readonly property real cy: root.height * 0.5
        readonly property real step: Math.min(root.height * 0.42, root.width * 0.3) / Math.max(1, root.workspaces.length)
        anchors.fill: parent
        opacity: Math.min(1, root.draw * 1.4)

        Rectangle {
            readonly property real r: map.step * 0.45
            x: map.cx - r; y: map.cy - r; width: r * 2; height: r * 2; radius: r
            color: Theme.main
        }
        MText {
            x: map.cx - implicitWidth / 2; y: map.cy + map.step * 0.5
            raw: root.output
            font.family: Theme.micro
            color: Theme.main
        }

        Repeater {
            model: root.workspaces
            Item {
                id: orbitItem
                required property var modelData
                required property int index
                readonly property real r: map.step * (index + 1.2)
                readonly property bool sel: index === root.wsIndex
                readonly property real a: (-140 + index * 37) * Math.PI / 180
                readonly property real px: map.cx + Math.cos(a) * r
                readonly property real py: map.cy + Math.sin(a) * r
                anchors.fill: parent

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: orbitItem.sel ? Theme.palette.yellow : Qt.alpha(Theme.ink, 0.3)
                        strokeWidth: orbitItem.sel ? 2 : 1
                        PathAngleArc { centerX: map.cx; centerY: map.cy; radiusX: orbitItem.r; radiusY: orbitItem.r; startAngle: -140 + orbitItem.index * 37; sweepAngle: 360 * root.draw }
                    }
                }
                Rectangle {
                    readonly property real sz: orbitItem.sel ? 22 : (orbitItem.modelData.isOccupied ? 14 : 10)
                    x: orbitItem.px - sz / 2; y: orbitItem.py - sz / 2; width: sz; height: sz; radius: sz / 2
                    color: orbitItem.sel ? Theme.palette.yellow : (orbitItem.modelData.isActive ? Theme.main : (orbitItem.modelData.isOccupied ? Theme.ink : "transparent"))
                    border.color: orbitItem.modelData.isUrgent ? Theme.alarm : Theme.ink
                    Behavior on width { NumberAnimation { duration: Theme.dur(140) } }
                    MouseArea {
                        anchors { fill: parent; margins: -10 }
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { root.wsIndex = orbitItem.index; root.winIndex = -1; root.jump(); }
                    }
                }
                MText {
                    x: orbitItem.px + 18; y: orbitItem.py - implicitHeight / 2
                    raw: String(orbitItem.modelData.idx).padStart(2, "0") + " " + (orbitItem.modelData.name || "SECTOR").toUpperCase()
                        + " (" + Compositor.windowsFor(orbitItem.modelData.id).length + ")"
                    maxLength: 40
                    font.family: Theme.micro
                    color: orbitItem.sel ? Theme.palette.yellow : Theme.ink
                    style: Text.Outline; styleColor: Theme.bg
                }
            }
        }
    }

    // huge sideways word
    Item {
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        width: title.implicitHeight * 0.8
        clip: true
        opacity: root.draw
        ScrambleText {
            id: title
            anchors.centerIn: parent
            rotation: -90
            target: "OVERVIEW"
            font.family: Theme.headline; font.weight: Font.Black
            font.pixelSize: Math.min(200, root.height * 0.18)
            font.variableAxes: ({ "wdth": 125 })
            color: Theme.main
        }
    }

    // the selected workspace and its windows
    Column {
        x: root.width * 0.62; y: root.height * 0.16
        width: root.width * 0.32
        spacing: 6
        opacity: root.draw
        Headline { text: "System"; font.pixelSize: 22 }
        ScrambleText {
            id: wsName
            target: root.ws ? (root.ws.name || "Sector " + root.ws.idx).toUpperCase() + " (" + root.windows.length + ")" : "NO SECTOR"
            maxLength: 40
            font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 46
            font.variableAxes: ({ "wdth": 125 })
            color: Theme.palette.yellow
        }
        MText {
            text: root.winIndex < 0 ? "ENTER // JUMP TO SECTOR   → // WINDOWS" : "ENTER // FOCUS WINDOW   ← // BACK"
            font.family: Theme.micro
            color: Qt.alpha(Theme.ink, 0.7)
        }
        Item { width: 1; height: 14 }
        Repeater {
            model: root.windows
            Rectangle {
                id: winRow
                required property var modelData
                required property int index
                readonly property bool sel: index === root.winIndex
                width: parent.width
                height: sel ? 64 : 40
                color: sel ? Theme.ink : "transparent"
                border.color: modelData.isFocused ? Theme.main : Qt.alpha(Theme.ink, 0.35)
                Behavior on height { NumberAnimation { duration: Theme.dur(120) } }
                MText {
                    x: 10; y: 6
                    raw: "W-" + String(winRow.index + 1).padStart(3, "0") + " // " + (winRow.modelData.appId || "APP").toUpperCase()
                    maxLength: 48
                    font.family: Theme.micro
                    color: winRow.sel ? Theme.bg : Theme.main
                }
                MText {
                    x: 10; y: winRow.sel ? 26 : 20
                    width: parent.width - 20
                    raw: winRow.modelData.title
                    maxLength: 160
                    font.pixelSize: winRow.sel ? 18 : 12
                    color: winRow.sel ? Theme.bg : Theme.ink
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { root.winIndex = winRow.index; root.jump(); }
                }
            }
        }
        MText {
            visible: root.windows.length === 0
            text: "NO SIGNAL // SECTOR EMPTY"
            font.family: Theme.micro
            color: Qt.alpha(Theme.ink, 0.5)
        }
    }

    MText {
        anchors { bottom: parent.bottom; bottomMargin: 14; horizontalCenter: parent.horizontalCenter }
        opacity: root.draw
        raw: "—" + root.workspaces.length + " sectors on " + root.output + ". Select a destination.—"
        font.pixelSize: 12
    }

    Cut { id: cut }
}
