import QtQuick
import QtQuick.Shapes
import qs.Theme
import qs.Services
import qs.Effects
import qs.Components
import "../Services/calendar.js" as CalJs

// What the whole-bar looks draw behind their widgets, on horizontal edges (LayoutJs.BAR_LOOKS).
// The shapes are drawn for a top edge and flipped for a bottom one; text never flips. On a side edge
// the whole drawing is turned (Edge.qml stage).
Item {
    id: root
    required property var edge
    property Item center                 // the middle slot (the notch's tab and the wire's dip follow it)
    readonly property string look: edge.look
    readonly property int size: edge.size
    readonly property bool flip: edge.face === "bottom"
    readonly property real centerLen: center && center.visible ? (edge.vertical ? center.height : center.width) : 0

    Item {
        anchors.fill: parent
        transform: Scale { yScale: root.flip ? -1 : 1; origin.y: root.height / 2 }

        // footer: a hairline on the inner side
        Rectangle { visible: root.look === "footer"; y: root.size - 3; width: parent.width; height: 3; color: Theme.ink }

        // vault: the slots of an inventory
        Row {
            visible: root.look === "vault"
            x: 4; y: 4; spacing: 4
            Repeater {
                model: root.look === "vault" ? Math.ceil(root.width / root.size) : 0
                Rectangle { width: root.size - 8; height: width; color: Qt.alpha(Theme.ink, 0.07); border.color: Qt.alpha(Theme.ink, 0.16) }
            }
        }

        // notch, pixel, breaking: solid color
        Rectangle { visible: ["notch", "pixel", "breaking"].indexOf(root.look) >= 0; width: parent.width; height: root.size; color: Theme.main }
        Shape {
            id: tab
            visible: root.look === "notch" && root.centerLen > 0
            readonly property real w: root.centerLen + 90
            x: (parent.width - w) / 2; width: w; height: root.height
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1; fillColor: Theme.main
                PathPolyline { path: [Qt.point(0, root.size - 1), Qt.point(tab.w, root.size - 1), Qt.point(tab.w - 22, root.height), Qt.point(22, root.height), Qt.point(0, root.size - 1)] }
            }
        }

        // pixel: blocks breaking off the lower edge, more of them the harder the CPU works
        Canvas {
            id: px
            visible: root.look === "pixel"
            y: root.size; width: parent.width; height: root.edge.over
            readonly property int cpu: Sys.cpu
            property color c: Theme.main
            onCpuChanged: requestPaint(); onCChanged: requestPaint(); onWidthChanged: requestPaint(); onVisibleChanged: requestPaint()
            onPaint: {
                const g = getContext("2d"); g.reset();
                if (!visible) return;
                g.fillStyle = c;
                for (let r = 0; r < 3; r++) for (let i = 0; i * 20 < width; i++) {
                    const n = Math.sin((i * 3 + r * 77) * 12.9898) * 43758.5453, v = n - Math.floor(n);
                    if (v < 0.45 - r * 0.2 + cpu / 100 * 0.55) g.fillRect(i * 20, r * 9, 20, 9);
                }
            }
            Watch { target: Sys; on: root.look === "pixel" }
        }

        // cable: one wire that dips around the middle widget
        Shape {
            visible: root.look === "cable"
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                id: wire
                readonly property real y0: root.edge.wireY
                readonly property real half: root.centerLen ? root.centerLen / 2 + 30 : 0
                readonly property real y1: half ? root.edge.wireDip : y0
                readonly property real a: root.width / 2 - half
                readonly property real b: root.width / 2 + half
                strokeColor: Theme.main; strokeWidth: 4; fillColor: "transparent"
                startX: 0; startY: y0
                PathLine { x: wire.a - 160; y: wire.y0 }
                PathCubic { x: wire.a; y: wire.y1; control1X: wire.a - 80; control1Y: wire.y0; control2X: wire.a - 80; control2Y: wire.y1 }
                PathLine { x: wire.b; y: wire.y1 }
                PathCubic { x: wire.b + 160; y: wire.y0; control1X: wire.b + 80; control1Y: wire.y1; control2X: wire.b + 80; control2Y: wire.y0 }
                PathLine { x: root.width; y: wire.y0 }
            }
        }

        // stairs: the last, thin step runs on across the screen
        Rectangle { visible: root.look === "stairs"; width: parent.width; height: 12; color: Qt.tint(Theme.bg, Qt.alpha(Theme.ink, 0.08)) }
    }

    // breaking: the song, the last messages and the next event run through the bar
    Loader {
        active: root.look === "breaking"
        width: root.width; height: root.size; y: root.flip ? root.height - root.size : 0
        sourceComponent: Marquee {
            readonly property var next: CalJs.next(Calendar.events, Date.now())
            readonly property var song: Players.current
            text: [song && song.trackTitle ? song.trackTitle + (song.trackArtist ? ", " + song.trackArtist : "") : ""]
                .concat(Notifs.history.slice(0, 3).map(e => e.app + ": " + e.summary), next ? [next.event.summary + " " + next.label] : [])
                .filter(s => s).join("  ///  ").toUpperCase().slice(0, 400) || root.edge.frame.wsName.toUpperCase()
            size: root.size * 0.68; speed: 70; color: Theme.bg
        }
    }

    // type: the workspace name, far too big, cut off by the bar
    Item {
        visible: root.look === "type"
        width: root.width; height: root.size; y: root.flip ? root.height - root.size : 0
        clip: true
        Repeater {
            model: root.look === "type" ? 2 : 0      // dim across the bar, then lit over its first third
            Item {
                id: layerItem
                required property int index
                width: index ? root.width * 0.35 : root.width; height: parent.height
                clip: true
                MText {
                    x: -10; anchors.verticalCenter: parent.verticalCenter
                    text: { const n = root.edge.frame.wsName.split(" // ")[0].toUpperCase() + " "; return n.repeat(Math.ceil(root.width / Math.max(200, n.length * root.size * 1.2)) + 1); }
                    elide: Text.ElideNone
                    font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: root.size * 2.4; font.letterSpacing: -root.size * 0.07; font.variableAxes: ({ "wdth": 125 })
                    color: layerItem.index ? Theme.main : Qt.tint(Theme.bg, Qt.alpha(Theme.ink, 0.12))
                }
            }
        }
    }
}
