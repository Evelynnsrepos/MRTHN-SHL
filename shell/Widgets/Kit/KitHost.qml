import QtQuick
import qs.Widgets.Kit
import "../../Services/layout.js" as LayoutJs

// One field-kit widget (sidebar or desktop). Ids come validated from layout.js and map to files here.
Loader {
    id: root
    required property var spec
    property var frame
    property var edge: null             // the sidebar it sits in
    property bool desktop: false
    property string card: "box"         // sidebar card look: box, ticks, plate, bare
    property bool plated: false         // on a solid color: free drawings get a card too
    property real cardWidth: 0          // sidebar: the column width; desktop: option width (default 460)
    property real zoom: 1               // how much bigger it is drawn than laid out
    rotation: typeof opts.tilt === "number" ? Math.max(-45, Math.min(45, opts.tilt)) : 0
    readonly property var opts: typeof spec === "string" ? ({}) : spec
    readonly property string file: LayoutJs.kitFile(spec)
    Component.onCompleted: if (file) setSource(Qt.resolvedUrl(file + ".qml"), { host: root })
    onStatusChanged: if (status === Loader.Error) console.warn("[layout] kit widget", file, "failed to load")
}
