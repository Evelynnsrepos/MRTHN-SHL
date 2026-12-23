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
// the inner edge), console (solid, a micro line on top), slab (flat color, a pull tab with arrows);
// card: how each widget's card is drawn. arrange: column, pile (cards overlap, the one you touch comes
// forward), tabs (names down the outer side, one widget at a time).
Scope {
    id: root
    required property var frame
    readonly property var spec: frame.profile.sidebar
    readonly property bool pinned: spec.mode === "pinned"
    readonly property bool slide: spec.mode === "slide"
    readonly property bool right: spec.side !== "left"
    readonly property string look: spec.look || "plain"
    readonly property int tierH: look === "console" ? 18 : 0
    readonly property string arrange: spec.arrange || "column"
    property int tab: 0
    readonly property int tabNow: Math.min(tab, Math.max(0, spec.widgets.length - 1))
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
            color: root.look === "wire" ? "transparent" : root.look === "slab" ? Theme.main : Qt.alpha(Theme.bg, root.look === "plate" || root.look === "console" ? 1 : root.look === "ruler" ? 0.8 : 0.94)
            // the inner edge: a hairline (plain, wire, ruler) or a heavy rule (plate, console)
            readonly property int ruleW: root.look === "plate" || root.look === "console" ? 3 : 1
            Rectangle {
                width: body.ruleW; height: parent.height; x: root.right ? 0 : parent.width - body.ruleW
                color: root.look === "plain" ? Qt.alpha(Theme.main, 0.35) : Theme.main
            }
            Column {        // slab: arrows on a tab halfway down the inner edge; click closes a sliding one
                visible: root.look === "slab"
                x: root.right ? 3 : parent.width - 15; anchors.verticalCenter: parent.verticalCenter; spacing: -4
                Repeater { model: 3; Word { text: root.right ? "›" : "‹"; font.pixelSize: 26; color: Theme.bg } }
                TapHandler { enabled: root.slide; onTapped: root.open = false }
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

            Flickable {     // tabs: the widgets' names, sideways down the outer side
                id: tabs
                visible: root.arrange === "tabs"
                x: root.right ? parent.width - width : 0; y: root.tierH; width: visible ? 34 : 0; height: parent.height - root.tierH
                contentHeight: tabCol.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: tabCol
                    spacing: 2
                    Repeater {
                        model: tabs.visible ? root.spec.widgets : []
                        Rectangle {
                            required property var modelData
                            required property int index
                            readonly property bool on: index === root.tabNow
                            width: 34; height: tabT.implicitWidth + 24
                            color: on ? (root.look === "slab" ? Theme.bg : Theme.main) : Qt.alpha(root.look === "slab" ? Theme.bg : Theme.ink, tabHover.hovered ? 0.3 : 0.12)
                            Word {
                                id: tabT
                                anchors.centerIn: parent; rotation: root.right ? 90 : -90
                                raw: typeof modelData === "string" ? modelData : modelData.id; maxLength: 14; font.pixelSize: 13
                                color: parent.on ? (root.look === "slab" ? Theme.main : Theme.bg) : root.look === "slab" ? Theme.bg : Theme.ink
                            }
                            HoverHandler { id: tabHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: root.tab = index }
                        }
                    }
                }
            }

            Flickable {
                anchors { fill: parent; margins: 16; topMargin: 16 + root.tierH; leftMargin: root.right ? 16 : 16 + tabs.width; rightMargin: root.right ? 16 + tabs.width : 16 }
                contentHeight: col.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: col
                    width: parent.width
                    readonly property bool pile: root.arrange === "pile"
                    spacing: pile ? 0 : 14
                    Repeater {
                        model: root.spec.widgets
                        Item {
                            id: slot
                            required property var modelData
                            required property int index
                            // pile: each card but the last shows 60 % of itself, alternately left and right, a little crooked
                            readonly property bool last: index === root.spec.widgets.length - 1
                            visible: root.arrange !== "tabs" || index === root.tabNow
                            width: col.width; height: col.pile && !last ? kit.height * 0.6 : kit.height
                            z: col.pile && touch.hovered ? 100 : index
                            Item {
                                width: kit.width; height: kit.height
                                x: col.pile && slot.index % 2 ? col.width - width : 0
                                rotation: col.pile && !touch.hovered ? [-1.6, 1.2, -0.8, 2][slot.index % 4] : 0
                                Behavior on rotation { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic } }
                                layer.enabled: rotation !== 0; layer.smooth: true
                                HoverHandler { id: touch }
                                Rectangle { visible: col.pile || root.look === "slab"; anchors.fill: parent; color: Theme.bg; border.color: Qt.alpha(Theme.main, touch.hovered ? 1 : 0.5); antialiasing: true }
                                KitHost {
                                    id: kit
                                    spec: slot.modelData; frame: root.frame; edge: root; card: root.spec.card || "box"
                                    plated: col.pile || root.look === "slab"
                                    cardWidth: col.pile ? col.width * 0.92 : col.width
                                }
                            }
                        }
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
