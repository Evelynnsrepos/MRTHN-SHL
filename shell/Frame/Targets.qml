import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// The shell marks your windows instead of framing the screen: registration brackets and a label
// tag on the focused window, a halftone veil over the other windows on screen, and an alarm tag on
// a window whose app has a notification up. Click-through, on the top layer (under fullscreen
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
    readonly property var wins: ws ? Compositor.niriState.windows.filter(w => w.workspaceId === ws.id && w.layout.onScreen) : []
    readonly property var focused: wins.find(w => w.isFocused) || null
    // niri 26.04 and older report positions for floating windows only. Without the focused window's
    // spot, the brackets frame the working area instead and the veil stays off.
    readonly property var focusedAny: ws ? Compositor.niriState.windows.find(w => w.workspaceId === ws.id && w.isFocused) || null : null
    readonly property bool placed: !!focused
    // more than one tile in the focused column: the tag then says which (col.row)
    readonly property bool stacked: !!focusedAny && !focusedAny.isFloating && Compositor.niriState.windows.some(w => w.id !== focusedAny.id && w.workspaceId === focusedAny.workspaceId && !w.isFloating && w.layout.col === focusedAny.layout.col)
    // tiled on 26.04: the working area, narrowed to the focused tile's band when its column is stacked
    readonly property var box: {
        if (placed) return focused.layout;
        if (!focusedAny) return null;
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

    function short(appId) { const p = String(appId || "?").split("."); return p[p.length - 1]; }

    // ── veil: halftone dots over every other window on screen ──
    Repeater {
        model: Config.screens.veil && root.focused ? root.wins.filter(w => !w.isFocused) : []
        Pattern {
            required property var modelData
            x: modelData.layout.x; y: modelData.layout.y
            width: modelData.layout.w; height: modelData.layout.h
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

        Repeater {
            model: 4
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

        // name plate on the top edge, kept clear of the top bar; fullscreen windows cover it (top layer)
        Row {
            id: tag
            x: target.pad + 30
            y: Math.max(target.pad - height / 2, root.reserved("top") - target.y)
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
