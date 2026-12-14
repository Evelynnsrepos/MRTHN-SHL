import QtQuick
import qs.Widgets
import "../Services/layout.js" as LayoutJs

// One widget in an edge slot. The id was validated against the catalog in layout.js, which maps it
// to a file in Widgets/; the widget gets its edge, its frame and its options through `host`.
Loader {
    id: root
    required property var spec           // "clock" or { id: "clock", …options }
    property var edge                    // the Edge it sits in (vertical, size, window, frame)
    readonly property var opts: typeof spec === "string" ? ({}) : spec
    readonly property string file: LayoutJs.widgetFile(spec)
    asynchronous: false
    property bool tucked: false          // moved into the edge's overflow menu
    visible: (!item || item.show) && !tucked
    Component.onCompleted: if (file) setSource(Qt.resolvedUrl("../Widgets/" + file + ".qml"), { host: root })
    onStatusChanged: if (status === Loader.Error) console.warn("[layout] widget", file, "failed to load")
}
