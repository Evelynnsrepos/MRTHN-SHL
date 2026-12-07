import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Effects

// One screen edge from the layout: start/center/end widget slots in one of four styles.
//   band     the Marathon frame: a black band flush to the edge, hairline on the inside
//   bar      a plain bar, opacity from the config
//   floating a bar held off the edge by `margin`, with an outline
//   islands  transparent; each non-empty slot is its own floating pill
// autohide "hover": a 2 px strip that opens while the pointer is on it.
PanelWindow {
    id: root
    required property var frame
    required property string which
    readonly property var spec: frame.edges[which]
    readonly property bool vertical: which === "left" || which === "right"
    readonly property string style: spec.style
    readonly property int size: spec.size
    readonly property int gap: style === "floating" || style === "islands" ? spec.margin : 0
    readonly property bool autohide: spec.autohide === "hover"
    property bool revealed: false
    readonly property bool open: !autohide || revealed
    readonly property bool band: style === "band"

    screen: frame.screen
    visible: style !== "none"
    anchors { top: which !== "bottom"; bottom: which !== "top"; left: which !== "right"; right: which !== "left" }
    margins { top: anchors.top ? gap : 0; bottom: anchors.bottom ? gap : 0; left: anchors.left ? gap : 0; right: anchors.right ? gap : 0 }
    implicitHeight: vertical ? 0 : (open ? size : 2)
    implicitWidth: vertical ? (open ? size : 2) : 0
    exclusionMode: autohide ? ExclusionMode.Normal : ExclusionMode.Auto
    exclusiveZone: autohide ? 0 : size
    color: band ? Theme.bg : "transparent"
    WlrLayershell.namespace: "mrthn-frame"
    WlrLayershell.layer: autohide ? WlrLayer.Overlay : WlrLayer.Top

    HoverHandler {
        enabled: root.autohide
        onHoveredChanged: if (hovered) { hideTimer.stop(); root.revealed = true; } else hideTimer.restart()
    }
    Timer { id: hideTimer; interval: Config.timings.autohide; onTriggered: root.revealed = false }

    // plain/floating background
    Rectangle {
        anchors.fill: parent
        visible: root.style === "bar" || root.style === "floating"
        color: Qt.alpha(Theme.bg, root.spec.opacity)
        border.width: root.style === "floating" ? 1 : 0
        border.color: Qt.alpha(Theme.main, 0.5)
    }
    // inner hairline: band and bar
    Draw {
        id: line
        visible: root.band || root.style === "bar"
        from: root.vertical ? (root.which === "right" ? "bottom" : "top") : (root.which === "bottom" ? "right" : "left")
        color: Qt.alpha(Theme.main, 0.35)
        width: root.vertical ? 1 : parent.width
        height: root.vertical ? parent.height : 1
        x: root.which === "left" ? parent.width - 1 : 0
        y: root.which === "top" ? parent.height - 1 : 0
        Component.onCompleted: play(600)
    }

    Glitch {
        id: glitch
        anchors.fill: parent
        visible: root.open
        Connections {
            target: root.frame
            function onWsChanged() { if (root.band && root.vertical) glitch.hit(); }
            function onPerfTick() { if (root.band && root.vertical) glitch.hit(); }
        }

        Item {
            id: content
            anchors.fill: parent
            // bands line up with the frame's inner edge, like the original frame
            anchors.leftMargin: root.vertical ? 0 : (root.band ? root.frame.left + 16 : 10)
            anchors.rightMargin: root.vertical ? 0 : (root.band ? root.frame.right + 16 : 10)
            anchors.topMargin: root.vertical ? (root.band ? root.frame.top + 14 : 10) : 0
            anchors.bottomMargin: root.vertical ? (root.band ? root.frame.bottom + 14 : 10) : 0

            Slot { name: "start" }
            Slot { name: "center" }
            Slot { name: "end" }
        }
    }

    component Slot: Rectangle {
        id: slot
        required property string name
        readonly property var list: root.spec[name] || []
        readonly property bool pill: root.style === "islands"
        readonly property int pad: pill ? 10 : 0
        visible: list.length > 0
        width: root.vertical ? root.size : grid.implicitWidth + pad * 2
        height: root.vertical ? grid.implicitHeight + pad * 2 : root.size
        color: pill ? Qt.alpha(Theme.bg, root.spec.opacity) : "transparent"
        border.width: pill ? 1 : 0
        border.color: Qt.alpha(Theme.main, 0.5)
        x: root.vertical ? (content.width - width) / 2 : (name === "start" ? 0 : name === "end" ? content.width - width : (content.width - width) / 2)
        y: root.vertical ? (name === "start" ? 0 : name === "end" ? content.height - height : (content.height - height) / 2) : (content.height - height) / 2
        Grid {
            id: grid
            anchors.centerIn: parent
            rows: root.vertical ? 0 : 1
            columns: root.vertical ? 1 : 0
            spacing: 8
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter
            Repeater {
                model: slot.list
                WidgetHost { required property var modelData; spec: modelData; edge: root }
            }
        }
    }

    // registration squares on the inner corners (top and bottom bands), kept inside the band
    Repeater {
        model: root.band && root.frame.profile.corners && !root.vertical ? 2 : 0
        Rectangle {
            required property int index
            x: index === 0 ? root.frame.left - 5 : root.width - root.frame.right - 4
            y: root.which === "top" ? root.height - 9 : 0
            width: 9; height: 9; color: "transparent"; border.color: Theme.main
        }
    }

    Scanlines { id: perfProbe; visible: root.band; property real hz: Compositor.refreshHz[root.frame.output] || 0; anchors.fill: parent; strength: 0.12 }
    // shortcut: frame times are recorded from the top edge only; a layout without a top edge records nothing.
    FrameAnimation {
        running: Perf.running && root.which === "top" && root.visible
        onTriggered: Perf.record(root.frame.output, frameTime, perfProbe.hz)
    }
}
