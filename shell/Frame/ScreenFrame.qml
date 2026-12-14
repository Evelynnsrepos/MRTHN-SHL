import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects
import QtQuick.Shapes
import "../Services/sys.js" as SysJs

// Marks that frame the working area of a monitor (screens.frame): corners, ruler ticks, a hairline
// outline, edge crosshairs, or letterbox rules with the monitor's name and size and the focused
// window's title as a subtitle. Three looks carry live readings on the frame itself: ruler (measured
// edges, the focused window marked on them, a reading in each corner), lattice (plus marks with
// readings, a ticker along the bottom) and chassis (a stepped frame with a meter arc in each corner).
// They sit in the outer gap around your windows. Click-through, top layer (under fullscreen).
PanelWindow {
    id: root
    required property var frame
    screen: frame.screen
    readonly property string look: Config.screens.frame
    visible: look !== "none"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    WlrLayershell.namespace: "mrthn-screenframe"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property color ink: Qt.alpha(Theme.main, 0.7)
    readonly property bool reads: visible && ["ruler", "lattice", "chassis", "letterbox"].indexOf(look) >= 0
    readonly property var ws: frame.activeWs
    readonly property string wsText: ws ? Config.wsLabel(ws.name, ws.idx).toUpperCase() : ""
    readonly property var win: ws ? Compositor.niriState.windows.find(w => w.workspaceId === ws.id && w.isFocused) || null : null
    readonly property string app: win ? String(win.appId || "?").split(".").pop().toUpperCase() : ""
    readonly property string title: win ? String(win.title || "") : ""
    // the focused window's horizontal span: its own spot when niri gives one, else its column's share
    readonly property var span: {
        if (!win) return null;
        if (win.layout && win.layout.onScreen) return { x: win.layout.x, w: win.layout.w };
        const cols = Compositor.niriState.windows.filter(w => w.workspaceId === ws.id && !w.isFloating).map(w => w.layout.col);
        const n = Math.max(1, Math.max.apply(null, cols.concat([1])));
        const c = Math.max(1, win.layout.col || 1), aw = width - frame.reserved("left") - frame.reserved("right");
        return { x: frame.reserved("left") + aw * (c - 1) / n, w: aw / n };
    }
    readonly property var net: Sys.nets[0] || null
    readonly property string netText: net ? "↓" + SysJs.human(net.rx) + " ↑" + SysJs.human(net.tx) : "NO LINK"
    readonly property string sysText: "CPU " + Sys.cpu + "%  RAM " + Sys.mem + "%" + (Sys.gpu >= 0 ? "  GPU " + Sys.gpu + "%" : "") + (Sys.temp >= 0 ? "  " + Sys.temp + "°" : "")
    // [label, value, kanji?]
    readonly property var corners: [["WS", wsText, Config.wsKanji], ["LOCAL", Qt.formatDateTime(clk.date, "hh:mm:ss"), false],
                                    ["SYS", sysText, false], ["NET", netText, false]]
    readonly property var marks: [["CPU", Sys.cpu + "%", false], ["RAM", Sys.mem + "%", false], ["GPU", Sys.gpu >= 0 ? Sys.gpu + "%" : "--", false],
                                  ["VOL", Audio.ready ? Math.round(Audio.volume * 100) + (Audio.muted ? " M" : "") : "--", false], ["NET", net ? SysJs.human(net.rx) : "--", false]]
    // [label, 0..1, text]; network on a log scale up to 100 MB/s
    readonly property var meters: [["CPU", Sys.cpu / 100, Sys.cpu + "%"], ["VOL", Audio.ready ? Audio.volume : 0, Audio.ready ? String(Math.round(Audio.volume * 100)) : "--"],
                                   ["RAM", Sys.mem / 100, Sys.mem + "%"], ["NET", net ? Math.min(1, Math.log10(1 + net.rx) / 8) : 0, net ? SysJs.human(net.rx) : "--"]]
    readonly property string tickerText: {
        const n = Notifs.history.slice(0, 4).map(e => e.app + ": " + e.summary);
        return ([wsText, title].concat(n).filter(t => t).join("  ■  ").toUpperCase().slice(0, 300)) || "NO TRAFFIC";
    }
    // points every `p` px along the edge of a w×h box (the lattice's ring of marks)
    function ring(w, h, p) {
        const out = [], nx = Math.max(1, Math.floor(w / p)), ny = Math.max(1, Math.floor(h / p));
        for (let i = 0; i <= nx; i++) { out.push({ x: i * w / nx, y: 0 }); out.push({ x: i * w / nx, y: h }); }
        for (let j = 1; j < ny; j++) { out.push({ x: 0, y: j * h / ny }); out.push({ x: w, y: j * h / ny }); }
        return out;
    }
    // the chassis outline: stepped corners, a notch top-middle for the tab, notches mid-side
    function chassis(w, h) {
        const s = 8, P = (x, y) => Qt.point(x, y), m = w / 2;
        return [P(0, 3 * s), P(0, 2 * s), P(s, 2 * s), P(s, s), P(2 * s, s), P(2 * s, 0),
                P(m - 90, 0), P(m - 80, 14), P(m + 80, 14), P(m + 90, 0),
                P(w - 2 * s, 0), P(w - 2 * s, s), P(w - s, s), P(w - s, 2 * s), P(w, 2 * s),
                P(w, h / 2 - 40), P(w - 8, h / 2 - 30), P(w - 8, h / 2 + 30), P(w, h / 2 + 40),
                P(w, h - 2 * s), P(w - s, h - 2 * s), P(w - s, h - s), P(w - 2 * s, h - s), P(w - 2 * s, h),
                P(2 * s, h), P(2 * s, h - s), P(s, h - s), P(s, h - 2 * s), P(0, h - 2 * s),
                P(0, h / 2 + 40), P(8, h / 2 + 30), P(8, h / 2 - 30), P(0, h / 2 - 40), P(0, 3 * s)];
    }
    // the working area, inset to the middle of niri's outer gap
    readonly property int inset: 4
    Item {
        id: area
        x: root.frame.reserved("left") + root.inset
        y: root.frame.reserved("top") + root.inset
        width: root.width - x - root.frame.reserved("right") - root.inset
        height: root.height - y - root.frame.reserved("bottom") - root.inset

        // corners: the plain looks have them; "corners" draws them long
        Repeater {
            model: ["corners", "ticks", "outline", "crosshair"].indexOf(root.look) >= 0 ? 4 : 0
            Item {
                required property int index
                readonly property bool r: index % 2 === 1
                readonly property bool b: index > 1
                readonly property int arm: root.look === "corners" ? 44 : 14
                x: r ? area.width - arm : 0; y: b ? area.height - arm : 0
                width: arm; height: arm
                Rectangle { x: parent.r ? parent.arm - 2 : 0; width: 2; height: parent.arm; color: Theme.main }
                Rectangle { y: parent.b ? parent.arm - 2 : 0; width: parent.arm; height: 2; color: Theme.main }
            }
        }

        // outline: a hairline all round
        Rectangle {
            visible: root.look === "outline"
            anchors.fill: parent
            color: "transparent"; border.color: Qt.alpha(Theme.main, 0.35); border.width: 1
        }

        // ticks: a ruler along each edge, every 40 px, longer every 200
        Repeater {
            model: root.look === "ticks" ? Math.max(0, Math.floor(area.width / 40) - 1) : 0
            Item {
                required property int index
                readonly property int len: (index + 1) % 5 === 0 ? 8 : 4
                x: (index + 1) * 40; width: 1; height: area.height
                Rectangle { width: 1; height: parent.len; color: root.ink }
                Rectangle { y: parent.height - parent.len; width: 1; height: parent.len; color: root.ink }
            }
        }
        Repeater {
            model: root.look === "ticks" ? Math.max(0, Math.floor(area.height / 40) - 1) : 0
            Item {
                required property int index
                readonly property int len: (index + 1) % 5 === 0 ? 8 : 4
                y: (index + 1) * 40; height: 1; width: area.width
                Rectangle { height: 1; width: parent.len; color: root.ink }
                Rectangle { x: parent.width - parent.len; height: 1; width: parent.len; color: root.ink }
            }
        }

        // crosshair: a small cross at the middle of each edge
        Repeater {
            model: root.look === "crosshair" ? 4 : 0
            Item {
                required property int index
                x: index === 0 || index === 1 ? area.width / 2 : index === 2 ? 0 : area.width
                y: index === 2 || index === 3 ? area.height / 2 : index === 0 ? 0 : area.height
                Rectangle { x: -8; width: 17; height: 1; color: Theme.main }
                Rectangle { y: -8; width: 1; height: 17; color: Theme.main }
            }
        }

        // letterbox: rules top and bottom with the monitor's name and size in the corners
        Repeater {
            model: root.look === "letterbox" ? 2 : 0
            Item {
                required property int index
                y: index === 0 ? 0 : area.height - 2
                width: area.width; height: 2
                Rectangle { width: parent.width; height: 2; color: Theme.main }
                MText {
                    x: 0; y: parent.index === 0 ? 4 : -height - 2
                    raw: parent.index === 0 ? (root.screen ? root.screen.name : "") : (root.screen ? root.screen.width + "×" + root.screen.height : "")
                    maxLength: 40
                    font.family: Theme.micro; font.pixelSize: 10; color: root.ink
                }
                MText {
                    x: parent.width - width; y: parent.index === 0 ? 4 : -height - 2
                    raw: parent.index === 0 ? Config.wsLabel(root.frame.activeWs ? root.frame.activeWs.name : "", root.frame.activeWs ? root.frame.activeWs.idx : 0).toUpperCase() : Compositor.kind.toUpperCase()
                    maxLength: 40
                    font.family: Config.wsKanji ? Theme.kanji : Theme.micro; font.pixelSize: 10; color: root.ink
                }
            }
        }
    
        // ── live readings shared by ruler, lattice, chassis and letterbox ──
        Loader { active: root.reads; sourceComponent: Item { Component.onCompleted: Sys.watching++; Component.onDestruction: Sys.watching = Math.max(0, Sys.watching - 1) } }
        SystemClock { id: clk; precision: SystemClock.Seconds; enabled: root.reads }

        // ruler: a measured edge all round, ticks every 10 px (longer every 50 and 100)
        Canvas {
            id: ruler
            visible: root.look === "ruler"
            anchors.fill: parent
            onWidthChanged: requestPaint(); onHeightChanged: requestPaint(); onVisibleChanged: requestPaint()
            property color c: root.ink
            onCChanged: requestPaint()
            onPaint: {
                const g = getContext("2d"); g.reset();
                if (!visible) return;
                g.strokeStyle = c; g.lineWidth = 1;
                const w = width, h = height;
                g.strokeRect(0.5, 0.5, w - 1, h - 1);
                g.beginPath();
                for (let x = 10; x < w; x += 10) { const l = x % 100 === 0 ? 12 : x % 50 === 0 ? 8 : 4; g.moveTo(x + 0.5, 0); g.lineTo(x + 0.5, l); g.moveTo(x + 0.5, h); g.lineTo(x + 0.5, h - l); }
                for (let y = 10; y < h; y += 10) { const l = y % 100 === 0 ? 12 : y % 50 === 0 ? 8 : 4; g.moveTo(0, y + 0.5); g.lineTo(l, y + 0.5); g.moveTo(w, y + 0.5); g.lineTo(w - l, y + 0.5); }
                g.stroke();
            }
        }
        // the focused window's span marked on the top and bottom rulers (niri reports it for floating
        // windows; on 26.04 tiled ones get their column's share of the strip instead)
        Repeater {
            model: root.look === "ruler" && root.span ? 2 : 0
            Rectangle {
                required property int index
                x: root.span.x - area.x; width: root.span.w
                y: index === 0 ? -2 : area.height - 3
                height: 5; color: Theme.accent
                Behavior on x { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic } }
                Behavior on width { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic } }
            }
        }
        Repeater {
            model: root.look === "ruler" ? 4 : 0
            Rectangle {
                required property int index
                x: (index % 2 ? area.width : 0) - 7; y: (index > 1 ? area.height : 0) - 7
                width: 14; height: 14; color: "transparent"; border.color: Theme.main; border.width: 2
            }
        }

        // lattice: plus marks every 110 px round the edge; a few carry readings
        Repeater {
            model: root.look === "lattice" ? root.ring(area.width, area.height, 110) : []
            Item {
                required property var modelData
                x: modelData.x; y: modelData.y
                Rectangle { x: -6; width: 13; height: 2; y: -1; color: root.ink }
                Rectangle { y: -6; height: 13; width: 2; x: -1; color: root.ink }
            }
        }
        Rectangle {
            visible: root.look === "lattice"
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 22; color: Theme.alarm
            clip: true
            Marquee {
                anchors.fill: parent
                text: root.tickerText
                size: 14; speed: 60; color: Theme.bg
            }
        }

        // chassis: a stepped frame with notches, the workspace on a tab, a meter arc in each corner
        Shape {
            visible: root.look === "chassis"
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Theme.main; strokeWidth: 3; fillColor: "transparent"
                joinStyle: ShapePath.MiterJoin
                PathPolyline { path: root.chassis(area.width, area.height) }
            }
        }
        Rectangle {
            visible: root.look === "chassis"
            x: area.width / 2 - 75; y: -2; width: 150; height: 18; color: Theme.main
            MText { anchors.centerIn: parent; raw: root.wsText; maxLength: 24; font.family: Config.wsKanji ? Theme.kanji : Theme.headline; font.weight: Font.Black; font.pixelSize: 11; color: Theme.bg }
        }
        Repeater {
            model: root.look === "chassis" ? root.meters : []
            Item {
                required property var modelData
                required property int index
                readonly property bool r: index % 2 === 1
                readonly property bool b: index > 1
                x: r ? area.width - 140 : 0; y: b ? area.height - 140 : 0
                width: 140; height: 140
                Canvas {
                    anchors.fill: parent
                    property real v: parent.modelData[1]
                    onVChanged: requestPaint()
                    property color c: Theme.main
                    property color hot: Theme.accent
                    onPaint: {
                        const g = getContext("2d"); g.reset();
                        const cx = parent.r ? width : 0, cy = parent.b ? height : 0;
                        const a0 = parent.r ? (parent.b ? Math.PI : Math.PI / 2) : (parent.b ? -Math.PI / 2 : 0);
                        const n = 14, seg = (Math.PI / 2) / n;
                        g.lineWidth = 5;
                        for (let k = 0; k < n; k++) {
                            const on = k / n < v;
                            g.strokeStyle = on ? (k / n > 0.7 ? hot : c) : Qt.rgba(c.r, c.g, c.b, 0.2);
                            g.beginPath(); g.arc(cx, cy, 92, a0 + k * seg + 0.02, a0 + (k + 1) * seg - 0.02); g.stroke();
                        }
                    }
                }
                MText {
                    x: parent.r ? parent.width - width - 22 : 22; y: parent.b ? parent.height - 50 : 20
                    text: parent.modelData[0]; font.family: Theme.micro; font.pixelSize: 10; color: Theme.main
                }
                MText {
                    x: parent.r ? parent.width - width - 22 : 22; y: parent.b ? parent.height - 36 : 34
                    raw: parent.modelData[2]; maxLength: 12
                    font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 15; color: Theme.ink
                }
            }
        }

        // corner readings: ruler puts them inside the corners, lattice on the top and left marks
        Repeater {
            model: root.look === "ruler" ? root.corners : root.look === "lattice" ? root.marks : []
            Column {
                required property var modelData
                required property int index
                readonly property bool lat: root.look === "lattice"
                readonly property bool r: !lat && index % 2 === 1
                readonly property bool b: !lat && index > 1
                x: lat ? (index < 3 ? 110 * (index + 1) + 8 : 8) : r ? area.width - width - 20 : 20
                y: lat ? (index < 3 ? 12 : 110 * (index - 2) + 8) : b ? area.height - height - 18 : 18
                MText { anchors.right: parent.r ? parent.right : undefined; text: parent.modelData[0]; font.family: Theme.micro; font.pixelSize: 10; color: Theme.main }
                MText {
                    anchors.right: parent.r ? parent.right : undefined
                    raw: parent.modelData[1]; maxLength: 40
                    font.family: parent.modelData[2] ? Theme.kanji : Theme.headline; font.weight: Font.Black
                    font.pixelSize: parent.lat ? 12 : parent.index === 1 ? 18 : 12
                    color: Theme.ink
                }
            }
        }

        // letterbox subtitle: the focused window's title on the bottom rule
        Rectangle {
            visible: root.look === "letterbox" && root.title !== ""
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: -6 }
            width: Math.min(area.width * 0.6, sub.implicitWidth + 24); height: 18
            color: Theme.bg
            clip: true
            Row {
                id: sub
                anchors.centerIn: parent
                spacing: 8
                MText { raw: "[" + root.app + "]"; maxLength: 34; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 12; color: Theme.accent }
                MText { raw: root.title; maxLength: 120; font.family: Theme.headline; font.pixelSize: 12; color: Theme.ink }
            }
        }
}
}
