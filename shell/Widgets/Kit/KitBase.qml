import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Components
import "../../Services/layout.js" as LayoutJs

// A field-kit card: micro title top left, note top right, the drawing below. The same card is used
// in the sidebar (fills its width) and on the desktop layer (option size scales it).
// A widget with `art` set (its own width and height) is a free drawing: it has no card unless one is
// picked, its body is laid out at that size, and it is scaled to the room it gets.
// Options every widget takes: tone (main, accent, ink, alarm) and card.
Item {
    id: root
    property var host
    readonly property var opts: host ? host.opts : ({})
    readonly property var frame: host ? host.frame : null
    readonly property var panels: frame ? frame.panels : null
    property string title: ""
    property string note: ""
    property size art: Qt.size(0, 0)
    readonly property bool free: art.width > 0
    property real lean: 0                           // free drawings: turned away at the right (+) or the left (-), like a helmet display
    property bool clickable: false                  // takes the pointer on the desktop too
    property bool framed: !free && (!host || !host.desktop)     // desktop widgets float bare on the wallpaper
    readonly property string card: LayoutJs.CARD_LOOKS.indexOf(opts.card) >= 0 ? opts.card : framed ? (host && host.card ? host.card : "box") : host && host.plated ? "box" : "bare"
    readonly property color tone: ({ main: Theme.main, accent: Theme.accent, ink: Theme.ink, alarm: Theme.alarm })[opts.tone] || Theme.main
    // the light sheet some are printed on, and the text on it
    readonly property color paper: opts.tone ? tone : Theme.ink
    readonly property color onPaper: opts.tone ? onTone : Theme.bg
    // text on top of the tone color
    readonly property color onTone: 0.3 * tone.r + 0.59 * tone.g + 0.11 * tone.b > 0.4 === Theme.bg.hslLightness < 0.5 ? Theme.bg : Theme.ink
    readonly property color dark: Qt.tint(Theme.bg, Qt.alpha(Theme.ink, 0.1))
    readonly property int inset: free && card === "bare" ? 0 : 12
    property real maxFit: 99                       // how far a sidebar may blow it up
    readonly property real fit: free ? Math.min(maxFit, (width - 2 * inset) / art.width) : 1
    // canvas pixels per drawing pixel (Pen.zoom)
    readonly property real zoom: fit * (host && host.zoom ? host.zoom : 1)
    property int bodyHeight: 200
    default property alias body: bodyItem.data
    readonly property alias bodyItem: bodyItem
    function opt(key, fallback) { return opts && opts[key] !== undefined ? opts[key] : fallback; }

    implicitWidth: free && (!host || host.desktop) ? (opts.width > 0 ? Math.max(40, Math.min(2000, opts.width)) : art.width + 2 * inset) : host && host.cardWidth > 0 ? host.cardWidth : 380
    implicitHeight: free ? art.height * fit + 2 * inset : bodyHeight + (title ? 30 : 8)

    // card looks: box (framed), ticks (L corners, a rule under the title), plate (solid, a heavy
    // rule, two corners cut), bare (nothing)
    Rectangle {
        anchors.fill: parent
        visible: root.card !== "bare"
        color: Qt.alpha(Theme.bg, root.card === "plate" ? 1 : root.card === "ticks" ? 0.45 : 0.85)
        border.color: root.card === "box" ? Qt.alpha(Theme.ink, 0.12) : "transparent"
        clip: root.card === "plate"
        Repeater {
            model: root.card === "plate" ? [[root.width, 0], [0, root.height]] : []
            Rectangle { required property var modelData; x: modelData[0] - 9; y: modelData[1] - 9; width: 18; height: 18; rotation: 45; color: root.tone; antialiasing: true }
        }
    }
    Repeater {
        model: root.card === "ticks" ? [[0, 0, 14, 2], [0, 0, 2, 14], [root.width - 14, root.height - 2, 14, 2], [root.width - 2, root.height - 14, 2, 14]] : []
        Rectangle { required property var modelData; x: modelData[0]; y: modelData[1]; width: modelData[2]; height: modelData[3]; color: root.tone }
    }
    Rectangle {
        visible: (root.card === "ticks" || root.card === "plate") && root.title !== ""
        x: 12; y: 24; width: root.width - 24; height: root.card === "plate" ? 2 : 1
        color: root.card === "plate" ? root.tone : Qt.alpha(root.tone, 0.4)
    }
    MText {
        visible: root.title !== ""
        x: 12; y: 9
        text: root.title
        font.family: Theme.micro; font.pixelSize: 10
        color: root.tone
    }
    MText {
        visible: root.note !== ""
        anchors { right: parent.right; rightMargin: 12 }
        y: 9
        raw: root.note
        maxLength: 40
        font.family: Theme.micro; font.pixelSize: 10
        color: Qt.alpha(Theme.ink, 0.45)
    }
    Item {
        id: bodyItem
        x: root.free ? root.inset : 12; y: root.free ? root.inset : root.title ? 26 : 4
        width: root.free ? root.art.width : root.width - 24
        height: root.free ? root.art.height : root.bodyHeight
        scale: root.fit; transformOrigin: Item.TopLeft
        layer.enabled: root.lean !== 0; layer.smooth: true      // turned edges stay smooth
        layer.textureSize: Qt.size(width * Math.max(1, root.zoom) * 1.5, height * Math.max(1, root.zoom) * 1.5)
        transform: Rotation { axis { x: 0; y: 1; z: 0 } angle: root.lean; origin.x: root.lean > 0 ? 0 : root.art.width; origin.y: root.art.height / 2 }
    }
}
