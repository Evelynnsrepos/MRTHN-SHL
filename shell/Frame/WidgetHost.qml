import QtQuick
import qs.Widgets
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
    Component.onCompleted: if (file) setSource(Qt.resolvedUrl("../Widgets/" + file + ".qml"), { host: root })
    onStatusChanged: if (status === Loader.Error) console.warn("[layout] widget", file, "failed to load")
}
