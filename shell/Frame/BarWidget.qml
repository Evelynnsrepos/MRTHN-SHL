import QtQuick
import qs.Theme
import qs.Widgets
import "../Services/layout.js" as LayoutJs

// One widget of an edge with the plate it sits on (LayoutJs.PLATES), as tall as the whole edge window.
// On a solid main or ink surface the widget is repainted dark (shaders/invert.frag).
Item {
    id: root
    required property var spec
    required property var edge
    property string slot: ""
    required property int index
    property int count: 1                // widgets in its slot
    property bool tucked: false
    readonly property alias item: host.item
    readonly property string id: LayoutJs.widgetId(spec)
    readonly property bool vertical: edge.vertical
    readonly property bool flip: edge.which === "bottom"
    // widgets that bring cells of their own only take a plate when asked for by name
    readonly property bool own: typeof spec === "object" && !!spec.plates && spec.plates !== "auto"
    readonly property string plate: {
        const p = LayoutJs.platesOf(edge.spec, spec);
        if (id === "spacer" || id === "divider") return "none";
        if (!own && ["workspaces", "taskbar", "wallet", "hints", "strip"].indexOf(id) >= 0 && (p === "cell" || p === "shingle")) return "none";
        if (vertical) return p === "none" || p === "cell" ? p : "solid";
        // the middle widget of these hangs lower than a plate made for the bar
        return ["shingle", "steps", "plugs"].indexOf(p) >= 0 && hangs ? "solid" : p;
    }
    readonly property bool hangs: slot === "center" && (edge.look === "cable" || edge.look === "notch")
    readonly property bool wired: edge.look === "cable"
    readonly property int dotY: wired ? edge.wireY : 4
    readonly property int full: vertical ? edge.size : edge.size + edge.over
    // steps count from the outer end of their slot
    readonly property int step: slot === "end" ? count - 1 - index : index
    readonly property int stepH: Math.max(24, Math.round(full - step * (full - 24) / 3))
    readonly property bool lastEnd: slot === "end" && index === count - 1
    // what it lies on: "" = dark, else the solid color under it
    readonly property bool onSolid: plate === "none" ? ["notch", "pixel", "breaking"].indexOf(edge.look) >= 0
                                  : plate === "steps" ? step < 2 : plate === "shingle" && lastEnd
    readonly property int pad: ({ none: 0, cell: 8, solid: 12, shingle: 26, steps: 16, plugs: 4 })[plate]
    // the row leaves 8 px between widgets; plates close that gap or overlap
    readonly property int tighten: ({ none: 0, cell: 4, solid: 8, shingle: 26, steps: 8, plugs: -18 })[plate]
    readonly property bool shown: (!host.item || host.item.show) && !tucked     // not host.visible: that is false while this item hides
    // the middle of the widget, measured from the screen edge
    readonly property real mid: vertical ? height / 2
        : plate === "steps" ? stepH / 2
        : plate === "plugs" ? (wired ? dotY + 14 + host.implicitHeight / 2 : Math.min(edge.size / 2 + 6, edge.size - host.implicitHeight / 2))
        : edge.look === "cable" && slot === "center" ? edge.wireDip
        : edge.look === "notch" && slot === "center" ? full / 2
        : edge.look === "hud" ? 10 + edge.size / 2 : edge.size / 2

    visible: shown
    implicitWidth: vertical ? edge.size : Math.max(1, host.implicitWidth + 2 * pad - tighten)
    implicitHeight: vertical ? host.implicitHeight + 2 * Math.min(6, pad) : full

    // ── the plate ──
    Rectangle {
        visible: root.plate === "cell" || root.plate === "solid"
        width: root.vertical ? root.width - 6 : host.implicitWidth + 2 * root.pad
        height: root.vertical ? root.height : root.plate === "cell" ? Math.min(root.hangs ? root.full : root.edge.size - 8, Math.max(28, host.implicitHeight + 4)) : root.edge.look === "breaking" ? root.edge.size : Math.min(root.edge.size, Math.max(28, host.implicitHeight + 10))
        x: root.vertical ? 3 : 0
        y: (root.flip ? root.height - root.mid : root.mid) - height / 2
        color: root.plate === "cell" ? Qt.tint(Theme.bg, Qt.alpha(Theme.ink, 0.16)) : Qt.alpha(Theme.bg, root.edge.look === "hud" ? 0.82 : 1)
    }
    Rectangle {
        visible: root.plate === "shingle"
        width: host.implicitWidth + 2 * root.pad - 12; height: root.edge.size
        x: 6; y: root.flip ? root.height - height : 0
        antialiasing: true
        color: root.lastEnd ? Theme.ink : Qt.tint(Theme.bg, Qt.alpha(Theme.ink, root.index % 2 ? 0.12 : 0.2))
        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.35, 0, root.edge.size * 0.175, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
    }
    Rectangle {
        visible: root.plate === "steps"
        width: root.width + 8 - root.tighten + 8; height: root.stepH
        y: root.flip ? root.height - height : 0
        color: root.step === 0 ? Theme.main : root.step === 1 ? Theme.ink : Qt.tint(Theme.bg, Qt.alpha(Theme.ink, Math.max(0.06, 0.3 - root.step * 0.06)))
    }
    Item {
        visible: root.plate === "plugs"
        x: root.width / 2 - 9; width: 1
        Rectangle { width: 2; x: -1; visible: root.wired; height: 12; y: root.flip ? root.height - root.dotY - 12 : root.dotY; color: Theme.main }
        Rectangle { width: root.wired ? 12 : 6; height: width; radius: width / 2; x: -width / 2; y: (root.flip ? root.height - root.dotY : root.dotY) - height / 2; color: Theme.ink }
    }

    WidgetHost {
        id: host
        spec: root.spec; edge: root.edge; slot: root.slot; tucked: root.tucked
        x: root.vertical ? (root.width - width) / 2 : root.pad
        y: Math.round(root.vertical ? (root.height - height) / 2 : (root.flip ? root.height - root.mid : root.mid) - height / 2)
        // app icons and colored cells keep their colors
        layer.enabled: root.onSolid && ["tray", "taskbar", "wallet"].indexOf(root.id) < 0
        layer.smooth: true
        layer.effect: ShaderEffect {
            property color ink: Theme.bg
            property color bg: Theme.bg
            fragmentShader: Qt.resolvedUrl("../shaders/invert.frag.qsb")
        }
    }
}
