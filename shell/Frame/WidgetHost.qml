import QtQuick
import qs.Widgets
import qs.Theme
import qs.Components
import "../Services/layout.js" as LayoutJs

// One widget in an edge slot. The id was validated against the catalog in layout.js, which maps it
// to a file in Widgets/; the widget gets its edge, its frame and its options through `host`.
Loader {
    id: root
    required property var spec           // "clock" or { id: "clock", …options }
    property var edge                    // the Edge it sits in (vertical, size, window, frame)
    property string slot: ""             // start | center | end
    readonly property var opts: typeof spec === "string" ? ({}) : spec
    readonly property string file: LayoutJs.widgetFile(spec)
    asynchronous: false
    property var inside: null            // the overflow menu it is shown in
    property bool tucked: false          // moved into the edge's overflow menu
    visible: (!item || item.show) && !tucked
    // a widget slanted on its own, on a bar that isn't (a slant bar skews whole slots)
    transform: Matrix4x4 { matrix: LayoutJs.widgetLook(root.spec) === "slant" && root.edge && root.edge.look !== "slant" ? Qt.matrix4x4(1, -0.25, 0, root.height * 0.125, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) : Qt.matrix4x4() }
    // A look picked for this one widget. Some draw plate, console or ruler themselves; for the rest it is drawn here.
    readonly property string own: LayoutJs.widgetId(spec) === "workspaces" ? "" : LayoutJs.widgetLook(spec)
    readonly property bool dressed: !!own && !!item && width > 12
        && (edge && edge.vertical ? (own === "console" ? ["workspaceName"] : []) : { plate: ["workspaceName", "clock", "windowTitle"], console: ["workspaceName", "clock"], ruler: ["clock"] }[own] || []).indexOf(LayoutJs.widgetId(spec)) < 0
    readonly property color hue: item && item.main ? item.main : Theme.main
    Rectangle {     // plate: a filled block with a heavy rule
        visible: root.dressed && root.own === "plate"
        z: -1; anchors { fill: parent; margins: -3 } color: Qt.tint(Theme.bg, Qt.alpha(root.hue, 0.3))
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 3; color: root.hue }
    }
    Rectangle {     // wire: a line with a square at each end
        visible: root.dressed && root.own === "wire"
        y: parent.height + 1; width: parent.width; height: 1; color: root.hue
        Rectangle { y: -2; width: 5; height: 5; color: root.hue }
        Rectangle { y: -2; x: parent.width - 5; width: 5; height: 5; color: root.hue }
    }
    Row {           // ruler: ticks under it, every fifth longer
        visible: root.dressed && root.own === "ruler"
        y: parent.height; spacing: 4
        Repeater { model: root.dressed && root.own === "ruler" ? Math.ceil(root.width / 5) : 0; Rectangle { required property int index; width: 1; height: index % 5 ? 3 : 6; color: root.hue } }
    }
    Rectangle {     // console: its name on a strip along the top
        visible: root.dressed && root.own === "console"
        y: -8; width: parent.width; height: 7; clip: true; color: root.hue
        MText { x: 2; y: -1; text: LayoutJs.widgetId(root.spec).toUpperCase(); font.family: Theme.micro; font.pixelSize: 7; color: Theme.bg }
    }
    Component.onCompleted: if (file) setSource(Qt.resolvedUrl("../Widgets/" + file + ".qml"), { host: root })
    onStatusChanged: if (status === Loader.Error) console.warn("[layout] widget", file, "failed to load")
}
