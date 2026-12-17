import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services
import qs.Components
import "../Services/niri.js" as NiriJs

// niri's scrolling strip as a live map: one block per column at its real width (scaled), stacked
// tiles split the block, the focused window filled, and a bracket around what is on screen. Each
// block shows the app and how long ago it was last focused. Click a block to focus that window.
// Options: width (max px, default 900; at most 45% of the edge). Horizontal edges only; niri only.
WidgetBase {
    id: root
    readonly property var strip: frame ? Compositor.stripFor(output) : []
    show: !vertical && Compositor.kind === "niri"
    // never more than 45% of its edge, so a narrow (portrait) monitor keeps room for the rest
    readonly property int maxW: Math.min(opt("width", 900), edge ? Math.round(edge.width * 0.45) : 900)
    readonly property int h: Math.max(16, thick - 14)

    // columns: [{ col, w, tiles: [win…] }] in strip order
    readonly property var cols: {
        const out = [];
        for (const w of strip) {
            const last = out[out.length - 1];
            if (last && last.col === w.layout.col) { last.tiles.push(w); last.w = Math.max(last.w, w.layout.w); }
            else out.push({ col: w.layout.col, w: w.layout.w, tiles: [w], onScreen: false });
        }
        // niri's spots, or the frame's rebuilt ones on 26.04 and older
        const sw = frame ? frame.screen.width : 0;
        for (const c of out) c.onScreen = c.tiles.some(t => { const b = frame ? frame.tileBox(t) : null; return b ? b.x + b.w > 0 && b.x < sw : t.isFocused; });
        return out;
    }
    readonly property real total: cols.reduce((s, c) => s + c.w, 0) || 1
    readonly property real gap: 4
    readonly property real scale: Math.min(0.22, (maxW - gap * cols.length) / total)
    implicitWidth: Math.max(60, cols.reduce((s, c) => s + c.w * scale + gap, 0))
    implicitHeight: h + 10

    function short(appId) { const p = String(appId || "?").split("."); return p[p.length - 1].toLowerCase(); }
    function blockX(i) { let x = 0; for (let k = 0; k < i; k++) x += cols[k].w * scale + gap; return x; }
    readonly property int firstOn: cols.findIndex(c => c.onScreen)
    readonly property int lastOn: { for (let i = cols.length - 1; i >= 0; i--) if (cols[i].onScreen) return i; return -1; }

    MText {
        visible: root.cols.length === 0
        anchors.verticalCenter: parent.verticalCenter
        text: "EMPTY SECTOR"
        font.family: Theme.micro; font.pixelSize: 11
        color: Qt.alpha(Theme.ink, 0.4)
    }

    // Delegates are keyed by position, not by the cols array: cols is rebuilt on every niri event,
    // and a fresh array made Qt tear down and rebuild every block and tile each time, which once
    // crashed in Qt's teardown (issue #10). Now only a change in count creates or deletes items.
    Repeater {
        model: root.cols.length
        Item {
            id: block
            required property int index
            readonly property var modelData: root.cols[index] ?? ({ col: -1, w: 0, tiles: [], onScreen: false })
            x: root.blockX(index)
            y: 5
            width: modelData.w * root.scale
            height: root.h
            Behavior on x { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic } }
            Column {
                anchors.fill: parent
                spacing: 2
                Repeater {
                    model: block.modelData.tiles.length
                    Rectangle {
                        id: tile
                        required property int index
                        readonly property var modelData: block.modelData.tiles[index] ?? ({})
                        readonly property bool focused: modelData.isFocused
                        readonly property string age: { Compositor.now; return focused ? "" : NiriJs.ageText(Compositor.focusAge(modelData)); }
                        width: block.width
                        height: (block.height - 2 * (block.modelData.tiles.length - 1)) / block.modelData.tiles.length
                        color: focused ? Theme.main : "transparent"
                        border.width: focused ? 0 : 1
                        border.color: modelData.isUrgent ? Theme.alarm : Qt.alpha(Theme.ink, block.modelData.onScreen ? 0.55 : 0.25)
                        Row {
                            anchors { left: parent.left; right: parent.right; leftMargin: 6; rightMargin: 6; verticalCenter: parent.verticalCenter }
                            visible: tile.height >= 11 && tile.width > 34
                            MText {
                                width: parent.width - ageTxt.implicitWidth
                                raw: root.short(tile.modelData.appId) + (tile.focused && tile.width > 160 ? " · " + tile.modelData.title : "")
                                maxLength: 60
                                font.family: Theme.micro; font.pixelSize: tile.height < 16 ? 8 : 10; font.capitalization: Font.AllUppercase
                                color: tile.focused ? Theme.bg : Qt.alpha(Theme.ink, block.modelData.onScreen ? 0.9 : 0.5)
                            }
                            MText {
                                id: ageTxt
                                visible: tile.width > 70
                                text: tile.age
                                font.family: Theme.micro; font.pixelSize: tile.height < 16 ? 8 : 10; font.capitalization: Font.AllUppercase
                                color: Qt.alpha(Theme.ink, 0.4)
                            }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Compositor.focusWindow(tile.modelData.id) }
                    }
                }
            }
        }
    }

    // the viewport: corner ticks around the columns that are on screen
    Item {
        id: view
        visible: root.firstOn >= 0
        x: root.firstOn >= 0 ? root.blockX(root.firstOn) - 4 : 0
        width: root.lastOn >= 0 && root.cols[root.lastOn] ? root.blockX(root.lastOn) + root.cols[root.lastOn].w * root.scale - x + 4 : 0
        y: 1; height: root.h + 8
        Behavior on x { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic } }
        Repeater {
            model: 4
            Item {
                required property int index
                readonly property bool r: index % 2 === 1
                readonly property bool b: index > 1
                x: r ? view.width - 8 : 0; y: b ? view.height - 8 : 0
                width: 8; height: 8
                Rectangle { x: parent.r ? 6 : 0; width: 2; height: 8; color: Theme.ink }
                Rectangle { y: parent.b ? 6 : 0; width: 8; height: 2; color: Theme.ink }
            }
        }
    }
}
