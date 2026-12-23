import QtQuick
import qs.Theme
import qs.Widgets
import qs.Services
import "../Services/layout.js" as LayoutJs

// One widget of an edge with the plate it sits on (LayoutJs.PLATES), as thick as the whole edge window.
// Everything is worked out as a length along the bar and a depth from the screen edge, so all four
// edges share it. On a side edge the widget stands upright, or lies down (LayoutJs.liesDown): then it
// is laid out as on a top bar and turned a quarter.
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
    readonly property bool lies: vertical && (LayoutJs.liesDown(edge.spec, spec)
        || id === "workspaces" && (LayoutJs.widgetLook(spec) || Config.screens.wsLook) !== "band")     // only the squares stand upright
    readonly property bool far: edge.which === "bottom" || edge.which === "right"      // depth counts from the other side
    // widgets that bring cells of their own only take a plate when asked for by name
    readonly property bool own: typeof spec === "object" && !!spec.plates && spec.plates !== "auto"
    readonly property string plate: {
        const p = LayoutJs.platesOf(edge.spec, spec);
        if (id === "spacer" || id === "divider") return "none";
        if (!own && ["workspaces", "taskbar", "wallet", "hints", "strip"].indexOf(id) >= 0 && (p === "cell" || p === "shingle")) return "none";
        // the middle widget of these hangs lower than a plate made for the bar
        return ["shingle", "steps", "plugs"].indexOf(p) >= 0 && hangs ? "solid" : p;
    }
    readonly property bool hangs: slot === "center" && (edge.look === "cable" || edge.look === "notch")
    readonly property bool wired: edge.look === "cable"
    readonly property int dotY: wired ? edge.wireY : 4
    readonly property int full: edge.full
    // the widget's own size along the bar and across it
    readonly property real along: !vertical || lies ? host.implicitWidth : host.implicitHeight
    readonly property real across: !vertical || lies ? host.implicitHeight : host.implicitWidth
    // steps count from the outer end of their slot
    readonly property int step: slot === "end" ? count - 1 - index : index
    readonly property int stepH: Math.max(vertical && !lies ? across + 8 : 24, Math.round(full - step * (full - 24) / 3))
    readonly property bool lastEnd: slot === "end" && index === count - 1
    // what it lies on: false = dark, else the solid color under it
    readonly property bool onSolid: plate === "none" ? ["notch", "pixel", "breaking"].indexOf(edge.look) >= 0
                                  : plate === "steps" ? step < 2 : plate === "shingle" && lastEnd
    // upright widgets are short along a side bar, so their plates need less
    readonly property int pad: (vertical && !lies ? { none: 0, cell: 6, solid: 8, shingle: 20, steps: 12, plugs: 4 } : { none: 0, cell: 8, solid: 12, shingle: 26, steps: 16, plugs: 4 })[plate]
    // the row leaves 8 px between widgets; plates close that gap or overlap
    readonly property int tighten: ({ none: 0, cell: 4, solid: 8, shingle: vertical && !lies ? 18 : 26, steps: 8, plugs: vertical ? -8 : -18 })[plate]
    readonly property bool shown: (!host.item || host.item.show) && !tucked     // not host.visible: that is false while this item hides
    readonly property real len: Math.max(1, along + 2 * pad - tighten)
    // how deep its middle sits, from the screen edge
    readonly property real mid: Math.round(plate === "steps" ? stepH / 2
        : plate === "plugs" ? (wired ? Math.min(dotY + 14 + across / 2, full - across / 2) : Math.min(edge.size / 2 + 6, edge.size - across / 2))
        : edge.look === "cable" && slot === "center" ? edge.wireDip
        : edge.look === "notch" && slot === "center" ? full / 2
        : edge.look === "hud" ? 10 + edge.size / 2 : edge.size / 2)

    visible: shown
    implicitWidth: vertical ? full : len
    implicitHeight: vertical ? len : full

    // a box `l` long and `d` deep, `at` along the bar and `depth` from the screen edge, as x/y/width/height
    function box(at, depth, l, d) {
        const y = far ? full - depth - d : depth;
        return vertical ? Qt.rect(y, at, d, l) : Qt.rect(at, y, l, d);
    }
    component Plate: Rectangle {
        property rect r
        x: r.x; y: r.y; width: r.width; height: r.height
    }

    // ── the plate ──
    Plate {
        visible: root.plate === "cell" || root.plate === "solid"
        readonly property real d: root.plate === "cell" ? Math.min(root.hangs ? root.full : root.edge.size - 8, Math.max(28, root.across + 4))
            : root.edge.look === "breaking" ? root.edge.size : Math.min(root.hangs ? root.full : root.edge.size, Math.max(28, root.across + 10))
        r: root.box(0, root.mid - d / 2, root.along + 2 * root.pad, d)
        color: root.plate === "cell" ? Qt.tint(Theme.bg, Qt.alpha(Theme.ink, 0.16)) : Qt.alpha(Theme.bg, root.edge.look === "hud" ? 0.82 : 1)
    }
    Plate {
        visible: root.plate === "shingle"
        readonly property real t: root.edge.size
        r: root.box(6, 0, root.along + 2 * root.pad - 12, t)
        antialiasing: true
        color: root.lastEnd ? Theme.ink : Qt.tint(Theme.bg, Qt.alpha(Theme.ink, root.index % 2 ? 0.12 : 0.2))
        transform: Matrix4x4 { matrix: root.vertical ? Qt.matrix4x4(1, 0, 0, 0, -0.35, 1, 0, root.edge.size * 0.175, 0, 0, 1, 0, 0, 0, 0, 1) : Qt.matrix4x4(1, -0.35, 0, root.edge.size * 0.175, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
    }
    Plate {
        visible: root.plate === "steps"
        r: root.box(0, 0, root.len + 8, root.stepH)
        color: root.step === 0 ? Theme.main : root.step === 1 ? Theme.ink : Qt.tint(Theme.bg, Qt.alpha(Theme.ink, Math.max(0.06, 0.3 - root.step * 0.06)))
    }
    Plate { visible: root.plate === "plugs" && root.wired; r: root.box(root.len / 2 - 10, root.dotY, 2, 12); color: Theme.main }
    Plate { visible: root.plate === "plugs"; readonly property int d: root.wired ? 12 : 6; r: root.box(root.len / 2 - 9 - d / 2, root.dotY - d / 2, d, d); radius: d / 2; color: Theme.ink }

    // the edge as a lying widget sees it: a top bar
    QtObject {
        id: flat
        readonly property bool vertical: false
        readonly property int size: root.edge.size
        readonly property real width: root.edge.height
        readonly property string look: root.edge.look
        readonly property string which: root.edge.which
        readonly property bool band: root.edge.band
        readonly property var spec: root.edge.spec
        readonly property var frame: root.edge.frame
        property int holds: 0
        property int passed: 0
        onHoldsChanged: { root.edge.holds += holds - passed; passed = holds; }
        Component.onDestruction: if (root.edge) root.edge.holds -= passed
    }
    WidgetHost {
        id: host
        spec: root.spec; edge: root.lies ? flat : root.edge; slot: root.slot; tucked: root.tucked
        readonly property rect r: root.box(root.pad, root.mid - root.across / 2, root.along, root.across)
        x: Math.round(r.x + (r.width - width) / 2); y: Math.round(r.y + (r.height - height) / 2)
        rotation: root.lies ? 90 : 0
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
