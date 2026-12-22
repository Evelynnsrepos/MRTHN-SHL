import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Widgets.Kit

// The sidebar: a column of field-kit widgets on the left or right. mode "pinned" reserves its space
// like a bar; "slide" stays hidden until toggled (ipc `sidebar`) or the pointer touches that screen
// edge, and closes when the pointer leaves; "off" draws nothing.
// look: plain, plate (solid, heavy rule), wire (no panel, a hairline with squares), ruler (ticks along
// the inner edge), console (solid, a micro line on top); card: how each widget's card is drawn.
Scope {
    id: root
    required property var frame
    readonly property var spec: frame.profile.sidebar
    readonly property bool pinned: spec.mode === "pinned"
    readonly property bool slide: spec.mode === "slide"
    readonly property bool right: spec.side !== "left"
    readonly property string look: spec.look || "plain"
    readonly property int tierH: look === "console" ? 18 : 0
    readonly property string which: right ? "right" : "left"
    property int holds: 0               // open media cards: don't slide away under them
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
        Timer { id: leave; interval: Config.timings.autohide; onTriggered: if (root.holds) restart(); else root.open = false }

        Rectangle {
            id: body
            readonly property real restX: root.shown ? 0 : (root.right ? root.spec.width : -root.spec.width)
            width: parent.width; height: parent.height
            x: restX
            Behavior on x { NumberAnimation { duration: Theme.dur(Theme.tSlow); easing.type: Easing.OutCubic } }
            color: root.look === "wire" ? "transparent" : Qt.alpha(Theme.bg, root.look === "plate" || root.look === "console" ? 1 : root.look === "ruler" ? 0.8 : 0.94)
            // the inner edge: a hairline (plain, wire, ruler) or a heavy rule (plate, console)
            readonly property int ruleW: root.look === "plate" || root.look === "console" ? 3 : 1
            Rectangle {
                width: body.ruleW; height: parent.height; x: root.right ? 0 : parent.width - body.ruleW
                color: root.look === "plain" ? Qt.alpha(Theme.main, 0.35) : Theme.main
            }
            Repeater {      // wire: squares at both ends of the line
                model: root.look === "wire" ? 2 : 0
                Rectangle {
                    required property int index
                    width: 10; height: 10; color: "transparent"; border.color: Theme.main; border.width: 2
                    x: root.right ? -4 : body.width - 6; y: index === 0 ? 10 : body.height - 20
                }
            }
            Canvas {        // ruler: ticks every 12 px down the inner edge, longer every 120
                visible: root.look === "ruler"
                anchors.fill: parent
                property color c: Theme.main
                onCChanged: requestPaint(); onHeightChanged: requestPaint(); onVisibleChanged: requestPaint()
                onPaint: {
                    const g = getContext("2d"); g.reset();
                    if (!visible) return;
                    const x0 = root.right ? 0.5 : width - 0.5, dir = root.right ? 1 : -1;
                    g.strokeStyle = c; g.lineWidth = 1; g.beginPath();
                    for (let y = 0; y < height; y += 12) { g.moveTo(x0, y + 0.5); g.lineTo(x0 + dir * (y % 120 === 0 ? 12 : 5), y + 0.5); }
                    g.stroke();
                }
            }
            Rectangle {     // console: a micro line across the top
                visible: root.look === "console"
                width: parent.width; height: root.tierH
                color: Qt.alpha(Theme.main, 0.12)
                MText {
                    x: 16; anchors.verticalCenter: parent.verticalCenter
                    text: "SIDEBAR // " + String(root.spec.widgets.length).padStart(2, "0") + " MODULES // " + root.frame.output
                    font.family: Theme.micro; font.pixelSize: 10; color: Theme.main
                }
            }

            Flickable {
                anchors { fill: parent; margins: 16; topMargin: 16 + root.tierH }
                contentHeight: col.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: col
                    width: parent.width
                    spacing: 14
                    Repeater {
                        model: root.spec.widgets
                        KitHost { required property var modelData; spec: modelData; frame: root.frame; edge: root; card: root.spec.card || "box"; cardWidth: col.width }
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
