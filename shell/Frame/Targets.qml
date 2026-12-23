import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects
import QtQuick.Shapes
import "../Services/niri.js" as NiriJs
import "../Services/kit.js" as KitJs

// The shell marks your windows instead of framing the screen: registration brackets and a label
// tag on the focused window, a halftone veil over the other windows on screen, and an alarm tag on
// a window whose app has a notification up. screens.outline picks how the focused window is marked:
// brackets (corner brackets), reticle (dashed target frame, crosshair, a leader to the plate), cable
// (a wire bundle from the top bar to the plate, a dotted path to the next window), stepped (pixel-
// stepped corners, slanted tab, dither under it) or ledger (rule bank down the left edge, the app's
// name sideways in outline), titlecard (the name big, half outside), spill (a colored plate slips out
// from behind the window), pixel (blocks crumbling off its side) or crossed (rules run past its corners). Click-through, on the top layer (under fullscreen
// windows and the shell's own panels). niri only: positions come from its IPC (25.08+).
//
// niri reports where tiles come to rest, not where they are mid-animation, so the brackets glide
// to the new spot (they lead the window a little) and the veil steps aside until the view settles.
PanelWindow {
    id: root
    required property var frame
    screen: frame.screen
    readonly property bool on: Compositor.kind === "niri" && (Config.screens.targets || Config.screens.veil)
    visible: on && !Compositor.overviewOpen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    WlrLayershell.namespace: "mrthn-targets"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // niri's positions are relative to the output; the fallback box keeps clear of the shell's edges
    function reserved(which) { return frame.reserved(which); }

    readonly property var ws: Compositor.activeWorkspace(frame.output)
    // niri 26.04 and older report positions for floating windows only: the frame rebuilds tiled
    // spots from sizes (Frame.tileBox)
    readonly property var wins: ws ? Compositor.niriState.windows.filter(w => w.workspaceId === ws.id).map(w => { const b = frame.tileBox(w); return b ? Object.assign({}, w, { layout: Object.assign({}, w.layout, b) }) : null; })
        .filter(w => w && w.layout.x < width && w.layout.x + w.layout.w > 0) : []
    readonly property var focused: wins.find(w => w.isFocused) || null
    readonly property var focusedAny: ws ? Compositor.niriState.windows.find(w => w.workspaceId === ws.id && w.isFocused) || null : null
    readonly property bool placed: !!focused
    // more than one tile in the focused column: the tag then says which (col.row)
    readonly property bool stacked: !!focusedAny && !focusedAny.isFloating && Compositor.niriState.windows.some(w => w.id !== focusedAny.id && w.workspaceId === focusedAny.workspaceId && !w.isFloating && w.layout.col === focusedAny.layout.col)
    // tiled on 26.04: the working area, narrowed to the focused tile's band when its column is stacked
    readonly property var box: {
        if (placed) return focused.layout;
        if (!focusedAny) return null;
        const t = frame.tileBox(focusedAny);
        if (t) return t;
        const top = reserved("top"), h = height - top - reserved("bottom");
        const band = Compositor.columnBand(focusedAny, top, h);
        const x = reserved("left") + 8, w = width - reserved("left") - reserved("right") - 16;
        return band ? { x: x, y: band.y, w: w, h: band.h } : { x: x, y: top + 8, w: w, h: h - 16 };
    }
    readonly property var alerted: {
        const apps = Notifs.popups.map(n => String(n.appName || "").toLowerCase()).filter(a => a);
        return wins.filter(w => apps.some(a => String(w.appId).toLowerCase().includes(a) || a.includes(String(w.appId).toLowerCase().split(".").pop())));
    }

    // the veil waits until the layout has stopped moving
    property bool settled: true
    readonly property string shape: wins.map(w => [w.id, w.layout.x, w.layout.y, w.layout.w, w.layout.h].join(",")).join(";") + (ws ? ws.id : "")
    onShapeChanged: { settled = false; settle.restart(); }
    Timer { id: settle; interval: 420; onTriggered: root.settled = true }

    // is the strip [x0, x1) on screen and clear of the other windows here? (marks that sit beside the window)
    function free(x0, x1) {
        if (x0 < 0 || x1 > width) return false;
        const boxes = frame.tiled ? Object.keys(frame.tiled.boxes).map(k => frame.tiled.boxes[k]) : [];
        const others = wins.map(w => w.layout).concat(boxes).filter(b => !box || b.x !== box.x || b.y !== box.y);
        return !others.some(b => b.x < x1 && b.x + b.w > x0);
    }
    function short(appId) { const p = String(appId || "?").split("."); return p[p.length - 1]; }

    // ── veil: halftone dots over every other window on screen ──
    Repeater {
        model: Config.screens.veil && root.focused ? NiriJs.veilRects(root.wins) : []
        Pattern {
            required property var modelData
            x: modelData.x; y: modelData.y
            width: modelData.w; height: modelData.h
            kind: "dots"; cell: 4
            fg: Qt.alpha(Theme.bg, 0.55)
            opacity: root.settled ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.dur(root.settled ? Theme.tBase : 60) } }
        }
    }

    // ── alarm tags on windows whose app has a notification up ──
    Repeater {
        model: root.alerted
        Rectangle {
            required property var modelData
            x: modelData.layout.x + modelData.layout.w - width - 10
            y: modelData.layout.y + 10
            width: alarmTxt.implicitWidth + 16; height: 20
            color: Theme.alarm
            opacity: root.settled ? 1 : 0
            MText { id: alarmTxt; anchors.centerIn: parent; text: "■ ALERT"; font.family: Theme.micro; font.pixelSize: 10; color: Theme.bg }
        }
    }

    // spill's plate: under every window, so only what sticks out shows
    PanelWindow {
        screen: root.frame.screen
        visible: root.visible && target.visible && target.look === "spill"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        mask: Region {}
        WlrLayershell.namespace: "mrthn-spill"
        WlrLayershell.layer: WlrLayer.Bottom
        Rectangle { x: target.x - 14; y: target.y - 14; width: target.width + 8; height: target.height + 8; rotation: -2; antialiasing: true; color: Theme.main }
    }

    // briefing pop-ups: a line from the window to its card
    Repeater {
        model: Config.screens.toast === "briefing" && root.frame.output === Compositor.focusedOutput ? root.alerted.slice(0, 1) : []
        Leader {
            required property var modelData
            readonly property string corner: Config.screens.notifications.corner
            x1: Math.max(20, Math.min(root.width - 20, modelData.layout.x + modelData.layout.w * 0.6)); y1: Math.max(40, Math.min(root.height - 40, modelData.layout.y + modelData.layout.h * 0.4))
            x2: corner.endsWith("Left") ? 440 : root.width - 440; y2: corner.startsWith("top") ? root.reserved("top") + 40 : root.height - root.reserved("bottom") - 40
            color: Qt.hsla((Theme.main.hslHue + 0.42) % 1, 0.9, 0.6, 1)
        }
    }

    // ── focus brackets + tag ──
    Item {
        id: target
        visible: Config.screens.targets && !!root.box
        readonly property var l: root.box
        readonly property real pad: 6
        x: l ? l.x - pad : 0
        y: l ? l.y - pad : 0
        width: l ? l.w + pad * 2 : 0
        height: l ? l.h + pad * 2 : 0
        Behavior on x { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }

        // focus change: the brackets close in from wide, like a lock-on
        property real squeeze: 0
        NumberAnimation on squeeze { id: lockOn; running: false; from: 18; to: 0; duration: Theme.dur(Theme.tSlow); easing.type: Easing.OutCubic }
        Connections { target: Compositor; function onNiriStateChanged() { if (root.focusedAny && root.focusedAny.id !== target.lastId) { target.lastId = root.focusedAny.id; lockOn.restart(); } } }
        property var lastId: null

        readonly property string look: Config.screens.outline
        Repeater {
            model: target.look === "brackets" || target.look === "reticle" ? 4 : 0
            Item {
                required property int index
                readonly property bool r: index % 2 === 1
                readonly property bool b: index > 1
                readonly property int arm: 28
                readonly property int t: 3
                x: (r ? target.width - arm + target.squeeze : -target.squeeze)
                y: (b ? target.height - arm + target.squeeze : -target.squeeze)
                width: arm; height: arm
                Rectangle { x: parent.r ? parent.arm - parent.t : 0; width: parent.t; height: parent.arm; color: Theme.main }
                Rectangle { y: parent.b ? parent.arm - parent.t : 0; width: parent.arm; height: parent.t; color: Theme.main }
            }
        }

        // ── reticle: dashed target frame, thin inner corners, a crosshair on the top-right, leader ──
        Shape {
            visible: target.look === "reticle"
            anchors.fill: parent
            ShapePath {
                strokeColor: Qt.alpha(Theme.main, 0.6); strokeWidth: 1; fillColor: "transparent"
                strokeStyle: ShapePath.DashLine; dashPattern: [3, 5]
                PathPolyline { path: [Qt.point(-4, -4), Qt.point(target.width + 4, -4), Qt.point(target.width + 4, target.height + 4), Qt.point(-4, target.height + 4), Qt.point(-4, -4)] }
            }
            ShapePath {
                strokeColor: Theme.accent; strokeWidth: 1.5; fillColor: "transparent"
                PathPolyline { path: [Qt.point(12, 46), Qt.point(12, 12), Qt.point(46, 12)] }
            }
            ShapePath {
                strokeColor: Theme.accent; strokeWidth: 1.5; fillColor: "transparent"
                PathPolyline { path: [Qt.point(target.width - 46, 12), Qt.point(target.width - 12, 12), Qt.point(target.width - 12, 46)] }
            }
        }
        Item {
            visible: target.look === "reticle"
            x: target.width - 4; y: 4
            Rectangle { x: -9; y: -9; width: 18; height: 18; radius: 9; color: "transparent"; border.color: Theme.accent; border.width: 2 }
            Rectangle { x: -13; y: -1; width: 26; height: 2; color: Theme.accent }
            Rectangle { x: -1; y: -13; width: 2; height: 26; color: Theme.accent }
        }
        Leader {
            visible: target.look === "reticle" && tag.room
            x1: tag.x - 4; y1: tag.y + tag.height / 2
            x2: target.width; y2: 0
            color: Theme.accent
        }

        // ── cable: a hairline round the window, a wire bundle from the top bar down to the plate ──
        Rectangle {
            visible: target.look === "cable"
            anchors.fill: parent; anchors.margins: target.pad - 1
            color: "transparent"; border.color: Theme.main; border.width: 1.5
        }
        Repeater {
            model: target.look === "cable" ? 3 : 0
            Cable {
                required property int index
                x1: target.width / 2 - 80 + index * 8; y1: root.reserved("top") - target.y - 2
                x2: tag.x - 2; y2: tag.y + 6 + index * 5
                color: Qt.alpha(Theme.main, 1 - index * 0.3)
                lineWidth: index === 0 ? 1.5 : 1
                ends: index === 0
                vertical: true
            }
        }
        Cable {
            visible: target.look === "cable" && target.x + target.width + 120 < root.width
            x1: target.width - target.pad; y1: target.height / 2
            x2: target.width + 110; y2: target.height / 2 - 90
            color: Qt.alpha(Theme.ink, 0.7)
            lineWidth: 1.5; split: 0
        }

        // ── stepped: pixel-stepped corners, a slanted tab behind the plate, a dither strip under it ──
        Shape {
            visible: target.look === "stepped"
            anchors.fill: parent
            ShapePath {
                strokeColor: Theme.main; strokeWidth: 2; fillColor: "transparent"
                joinStyle: ShapePath.MiterJoin
                PathPolyline {
                    readonly property real w: target.width
                    readonly property real h: target.height
                    readonly property real s: 8
                    path: [Qt.point(0, 3 * s), Qt.point(0, 2 * s), Qt.point(s, 2 * s), Qt.point(s, s), Qt.point(2 * s, s), Qt.point(2 * s, 0),
                           Qt.point(w - 2 * s, 0), Qt.point(w - 2 * s, s), Qt.point(w - s, s), Qt.point(w - s, 2 * s), Qt.point(w, 2 * s),
                           Qt.point(w, h - 2 * s), Qt.point(w - s, h - 2 * s), Qt.point(w - s, h - s), Qt.point(w - 2 * s, h - s), Qt.point(w - 2 * s, h),
                           Qt.point(2 * s, h), Qt.point(2 * s, h - s), Qt.point(s, h - s), Qt.point(s, h - 2 * s), Qt.point(0, h - 2 * s), Qt.point(0, 3 * s)]
                }
            }
            ShapePath {
                strokeColor: "transparent"; fillColor: Theme.main
                PathPolyline { path: [Qt.point(tag.x - 14, tag.y + tag.height), Qt.point(tag.x - 4, tag.y), Qt.point(tag.x + tag.width + 4, tag.y), Qt.point(tag.x + tag.width + 14, tag.y + tag.height)] }
            }
        }
        Row {
            visible: target.look === "stepped"
            x: 16; y: target.height + 2
            width: target.width - 32; height: 5
            spacing: 2
            Repeater {
                model: target.look === "stepped" ? Math.max(0, Math.floor((target.width - 32) / 16)) : 0
                Rectangle { required property int index; width: 14; height: 5; color: Theme.main; opacity: ((index * 37) % 9 + 1) / 10 }
            }
        }

        // ── ledger: a heavy rule down the left edge, a ragged rule bank beside it, the name sideways ──
        Rectangle { visible: target.look === "ledger"; x: target.pad - 3; y: target.pad; width: 3; height: target.height - target.pad * 2; color: Theme.main }
        Rectangle { visible: target.look === "ledger"; x: target.width - target.pad; y: target.pad; width: 1; height: target.height - target.pad * 2; color: Qt.alpha(Theme.main, 0.4) }
        // the bank and the name go outside the window, on whichever side has room; with none they stay off
        readonly property int ledgerSide: root.free(target.x - 64, target.x) ? -1 : root.free(target.x + target.width, target.x + target.width + 64) ? 1 : 0
        RuleBank {
            visible: target.look === "ledger" && target.ledgerSide !== 0
            x: target.ledgerSide < 0 ? target.pad - 3 - width : target.width - target.pad + 3; y: target.pad + 40
            width: 54
            rows: Math.max(1, Math.floor((target.height - target.pad * 2 - 48) / 22) + 1)
            pitch: 22; from: target.ledgerSide < 0 ? "right" : "left"
            color: Theme.main
        }
        MText {
            visible: target.look === "ledger" && target.ledgerSide !== 0
            x: target.ledgerSide < 0 ? target.pad - 12 - height : target.width - target.pad + 12; y: target.height - target.pad - 8
            transformOrigin: Item.TopLeft
            rotation: -90
            raw: root.focusedAny ? root.short(root.focusedAny.appId).toUpperCase() : ""
            maxLength: 24
            font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 44
            color: "transparent"
            style: Text.Outline; styleColor: Theme.main
        }

        // ── titlecard: corner squares and the app's name, half outside the window ──
        Repeater {
            model: target.look === "titlecard" ? 4 : 0
            Rectangle { required property int index; width: 11; height: 11; color: Theme.main; x: index % 2 ? target.width - 8 + target.squeeze : -3 - target.squeeze; y: index > 1 ? target.height - 8 + target.squeeze : -3 - target.squeeze }
        }
        Word {
            visible: target.look === "titlecard"
            x: 2; y: Math.max(-height * 0.55, root.reserved("top") - target.y - 14)
            raw: root.focusedAny ? root.short(root.focusedAny.appId) : ""; maxLength: 20
            font.pixelSize: 58; font.letterSpacing: -2; color: Theme.main; style: Text.Outline; styleColor: Theme.bg
        }
        // ── spill: the plate itself is behind the window (below); this is its label ──
        Rectangle {
            visible: target.look === "spill"
            x: -4; y: target.height - 26; width: spillT.implicitWidth + 20; height: 32; rotation: -2; color: Theme.bg
            Word { id: spillT; anchors.centerIn: parent; raw: root.focusedAny ? root.short(root.focusedAny.appId) + (root.focusedAny.title ? " / " + root.focusedAny.title : "") : ""; maxLength: 34; font.pixelSize: 15; color: Theme.main }
        }
        // ── pixel: blocks off the right side, off the left when only that is free, else just inside ──
        Pen {
            id: crumbs
            visible: target.look === "pixel"
            readonly property bool outR: root.free(target.x + target.width, target.x + target.width + 72)
            readonly property bool outL: !outR && root.free(target.x - 72, target.x)
            readonly property bool inside: !outR && !outL
            width: 72; height: Math.max(0, target.height - 2 * target.pad); y: target.pad
            x: inside ? target.width - target.pad - 36 : outL ? target.pad - 72 : target.width - target.pad
            deps: [Theme.main, height, outL, inside, visible]
            pen: g => { g.fillStyle = Theme.main; for (let r = 0; r * 12 < height; r++) for (let c = 0; c < (inside ? 2 : 4); c++) if (KitJs.rnd(r * 4 + c + 5) > (inside ? 0.45 : 0.22) + c * 0.2) g.fillRect(outL || inside ? (inside ? 36 : 72) - (c + 1) * 18 : c * 18, r * 12, 18, Math.min(12, height - r * 12)); }
        }
        // ── crossed: the window's edges drawn across the whole screen ──
        Repeater {
            model: target.look === "crossed" ? 4 : 0
            Rectangle {
                required property int index
                readonly property bool level: index < 2
                color: Theme.ink
                x: level ? -target.x : index === 2 ? target.pad - 2 - target.squeeze : target.width - target.pad + target.squeeze
                y: !level ? -target.y : index === 0 ? target.pad - 2 - target.squeeze : target.height - target.pad + target.squeeze
                width: level ? root.width : 2; height: level ? 2 : root.height
            }
        }
        Rectangle {
            visible: target.look === "crossed"
            x: target.pad; y: Math.max(target.pad - height, root.reserved("top") - target.y); width: crossT.implicitWidth + 16; height: 22; color: Theme.bg
            Micro { id: crossT; anchors.centerIn: parent; raw: root.focusedAny ? root.short(root.focusedAny.appId) + " · " + Math.round(root.focusedAny.layout.w) + "×" + Math.round(root.focusedAny.layout.h) : ""; maxLength: 50; font.pixelSize: 13; color: Theme.main }
        }

        // name plate on the top edge, kept clear of the top bar; fullscreen windows cover it (top layer)
        Row {
            id: tag
            visible: ["titlecard", "spill", "crossed"].indexOf(target.look) < 0
            x: target.look === "reticle" ? (room ? target.width + 60 : target.width - width - 56) : target.look === "stepped" ? target.pad + 34 : target.look === "ledger" ? target.pad + 10 : target.pad + 30
            y: target.look === "reticle" ? (room ? Math.max(-height - 10, root.reserved("top") - target.y + 4) : target.pad + 22)
             : target.look === "ledger" || target.look === "cable" ? target.pad + 10
             : Math.max(target.pad - height / 2, root.reserved("top") - target.y)
            // reticle: the plate sits beside the window when there's room, else inside its top-right corner
            readonly property bool room: root.free(target.x + target.width, target.x + target.width + 340)
            height: 22
            Rectangle {
                width: idx.implicitWidth + 14; height: parent.height; color: Theme.main
                MText { id: idx; anchors.centerIn: parent; text: root.ws && root.focusedAny ? String(root.ws.idx).padStart(2, "0") + "·" + (root.focusedAny.isFloating ? "F" : root.focusedAny.layout.col + (root.stacked ? "." + root.focusedAny.layout.row : "")) : ""; font.family: Theme.micro; font.pixelSize: 11; color: Theme.bg }
            }
            Rectangle {
                width: app.implicitWidth + 16; height: parent.height; color: Theme.ink
                MText {
                    id: app; anchors.centerIn: parent
                    raw: root.focusedAny ? root.short(root.focusedAny.appId).toUpperCase() : ""
                    maxLength: 32
                    font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 13
                    color: Theme.bg
                }
            }
            Item {
                width: Math.min(info.implicitWidth + 12, Math.max(0, target.width - 220)); height: parent.height
                clip: true
                Row {
                    id: info
                    x: 10; anchors.verticalCenter: parent.verticalCenter
                    spacing: 10
                    ScrambleText {
                        target: root.focusedAny ? root.focusedAny.title : ""
                        maxLength: 90
                        font.family: Theme.micro; font.pixelSize: 11
                        color: Qt.alpha(Theme.ink, 0.6)
                    }
                    MText {
                        text: root.focusedAny ? Math.round(root.focusedAny.layout.w) + "×" + Math.round(root.focusedAny.layout.h) : ""
                        font.family: Theme.micro; font.pixelSize: 11
                        color: Qt.alpha(Theme.ink, 0.35)
                    }
                }
            }
        }
    }
}
