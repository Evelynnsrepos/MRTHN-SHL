import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects
import QtQuick.Shapes
import "../Services/layout.js" as LayoutJs

// Workspace-switch HUD: a band sweeps across the screen carrying the new name. Other looks
// (screens.wsLook): trajectory (every workspace on a line, a ring on yours), ring (a sector ring that
// fills yours), wall (a tilted wall of the name, your row lit), stack (slanted slabs, the one before
// and after yours above and below). Off with "screens.hud": false; held for "timings.hud" ms.
PanelWindow {
    id: hud
    required property var frame
    readonly property var root: frame
    property bool ready: false          // not on startup
    function flash(test) {
        if (!ready || !Theme.motionOn || Perf.running || !(test || Config.screens.hud) || Compositor.boardOpen) return;
        hudText.text = root.activeWs ? (root.activeWs.name || "Sector").toUpperCase() : "";
        if (look !== "band") { deckIn.restart(); hold.restart(); return; }
        band.show(Theme.tBase);
        idxIn.restart();
        hold.restart();
    }
    // the number rolls from the old sector to the new one once the strip is across
    property string idx: "00"
    Timer { id: idxIn; interval: Theme.dur(Theme.tBase); onTriggered: hud.idx = root.activeWs ? String(root.activeWs.idx).padStart(2, "0") : "00" }
    Timer { running: true; interval: 1500; onTriggered: { hud.idx = root.activeWs ? String(root.activeWs.idx).padStart(2, "0") : "00"; hud.ready = true; } }
    Timer { id: hold; interval: Config.timings.hud; onTriggered: { if (hud.look === "band") band.hide(Theme.tBase); else deckOut.restart(); } }
    // tabs and shingle are bar looks; their switch flash is the stack's
    readonly property string look: ["tabs", "shingle"].indexOf(Config.screens.wsLook) >= 0 ? "stack" : Config.screens.wsLook
    // a look picked in the middle of a flash: the old one would never be told to leave, and cover the screen for good
    onLookChanged: { hold.stop(); deckIn.stop(); deck.opacity = 0; band.clear(); }
    readonly property var list: root.workspaces
    readonly property int act: Math.max(0, list.findIndex(w => w.isActive))
    function word(w) { return w ? (w.name || "Sector").toUpperCase() : ""; }
    function twin(w) { return w ? LayoutJs.cjkNumber(w.idx) + "区" : ""; }

    screen: root.screen
    visible: band.progress > 0 || deck.opacity > 0
    // the band is a strip; the other looks need the whole screen (still click-through)
    anchors { left: true; right: true; top: look !== "band"; bottom: look !== "band" }
    implicitHeight: 120
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    WlrLayershell.namespace: "mrthn-hud"
    WlrLayershell.layer: WlrLayer.Overlay

    Wipe {
        id: band
        anchors.fill: parent
        dir: "right"
        progress: 0
        barColor: Theme.accent
        Rectangle {
            anchors.fill: parent
            color: Theme.main
            // a hard block on the left edge, as on a cargo label
            Rectangle {
                x: root.left; width: 150; height: parent.height
                color: Theme.bg
                MText {
                    anchors.centerIn: parent
                    text: "//"
                    font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 96
                    color: Theme.main
                }
            }
            Roll {
                anchors { right: parent.right; rightMargin: root.right + 40; verticalCenter: parent.verticalCenter }
                value: hud.idx
                family: Theme.headline; weight: Font.Black; pixelSize: 64
                color: Theme.bg
                duration: 420
            }
            MText {
                anchors { left: parent.left; leftMargin: root.left + 180; top: parent.top; topMargin: 12 }
                text: "SECTOR CHANGE // " + root.output
                font.family: Theme.micro
                color: Theme.bg
            }
            MText {
                id: hudText
                anchors.centerIn: parent
                font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 72
                font.variableAxes: ({ "wdth": 125 })
                color: Theme.bg
            }
            Scanlines { anchors.fill: parent; strength: 0.14 }
        }
    }

    // ── the other looks ──
    Item {
        id: deck
        anchors.fill: parent
        opacity: 0
        property real grow: 0                  // 0..1 as it builds in
        SequentialAnimation {
            id: deckIn
            ScriptAction { script: { deck.opacity = 1; deck.grow = 0; } }
            NumberAnimation { target: deck; property: "grow"; to: 1; duration: Theme.dur(Theme.tSlow); easing.type: Easing.OutCubic }
        }
        SequentialAnimation {
            id: deckOut
            NumberAnimation { target: deck; property: "opacity"; to: 0; duration: Theme.dur(Theme.tFast) }
        }
        Rectangle { anchors.fill: parent; color: Qt.alpha(Theme.bg, 0.55) }

        // trajectory: every workspace on one line across the screen
        Item {
            id: tr
            visible: hud.look === "trajectory"
            anchors.fill: parent
            readonly property real x0: width * 0.12
            readonly property real pitch: hud.list.length > 1 ? width * 0.76 / (hud.list.length - 1) : 0
            readonly property real cy: height * 0.55
            Shape {
                ShapePath {
                    strokeColor: Theme.main; strokeWidth: 3; fillColor: "transparent"
                    PathPolyline { path: [Qt.point(tr.x0, tr.cy), Qt.point(tr.x0 + hud.act * tr.pitch * deck.grow, tr.cy)] }
                }
                ShapePath {
                    strokeColor: Theme.main; strokeWidth: 3; fillColor: "transparent"
                    strokeStyle: ShapePath.DashLine; dashPattern: [1, 3]
                    PathPolyline { path: [Qt.point(tr.x0 + hud.act * tr.pitch, tr.cy), Qt.point(tr.x0 + Math.max(0, hud.list.length - 1) * tr.pitch, tr.cy)] }
                }
            }
            Repeater {
                model: hud.look === "trajectory" ? hud.list : []
                Item {
                    required property var modelData
                    required property int index
                    readonly property bool on: index === hud.act
                    x: parent.x0 + index * parent.pitch; y: parent.cy
                    Rectangle { x: -7; y: -7; width: 14; height: 14; radius: 7; color: parent.index < hud.act ? Theme.main : Theme.bg; border.color: Theme.main; border.width: 2; visible: !parent.on }
                    Rectangle { visible: parent.on; x: -26; y: -26; width: 52; height: 52; radius: 26; color: "transparent"; border.color: Theme.accent; border.width: 3; scale: 2 - deck.grow }
                    Rectangle { visible: parent.on; x: -40; y: -40; width: 80; height: 80; radius: 40; color: "transparent"; border.color: Qt.alpha(Theme.accent, 0.5); border.width: 1 }
                    Rectangle { visible: parent.on; x: -7; y: -7; width: 14; height: 14; radius: 7; color: Theme.accent }
                    MText { x: -width / 2; y: 30; text: String(parent.modelData.idx).padStart(2, "0"); font.family: Theme.micro; font.pixelSize: 12; color: parent.on ? Theme.accent : Theme.main; visible: !parent.on }
                }
            }
            Row {
                x: parent.x0 + hud.act * parent.pitch - width / 2; y: parent.cy - 150
                spacing: 14
                MText { raw: hud.word(hud.list[hud.act]); maxLength: 30; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 84; font.variableAxes: ({ "wdth": 125 }); color: Theme.ink }
                MText { anchors.bottom: parent.bottom; anchors.bottomMargin: 10; text: hud.twin(hud.list[hud.act]); font.family: Theme.kanji; font.pixelSize: 44; color: Theme.main }
            }
            MText {
                x: parent.x0 + hud.act * parent.pitch - width / 2; y: parent.cy + 60
                text: String(hud.act + 1).padStart(2, "0") + " / " + String(hud.list.length).padStart(2, "0") + " // " + root.output
                font.family: Theme.micro; font.pixelSize: 13; color: Theme.accent
            }
        }

        // ring: one sector per workspace, yours fills
        Item {
            visible: hud.look === "ring"
            anchors.centerIn: parent
            width: 340; height: 340
            scale: 0.6 + 0.4 * deck.grow
            Canvas {
                anchors.fill: parent
                property var l: hud.list
                property real g: deck.grow
                property color c: Theme.main
                property color hot: Theme.accent
                onLChanged: requestPaint(); onGChanged: requestPaint()
                onPaint: {
                    const x = getContext("2d"); x.reset();
                    const n = Math.max(1, l.length), seg = 2 * Math.PI / n, cx = width / 2, cy = height / 2;
                    for (let i = 0; i < l.length; i++) {
                        const a0 = -Math.PI / 2 + i * seg + 0.05, a1 = a0 + seg - 0.1, on = l[i].isActive;
                        x.strokeStyle = on ? hot : Qt.rgba(c.r, c.g, c.b, i < hud.act ? 0.9 : 0.35);
                        x.lineWidth = on ? 30 : 20;
                        x.beginPath(); x.arc(cx, cy, 130, a0, on ? a0 + (a1 - a0) * g : a1); x.stroke();
                        for (let k = 0; k < 10; k++) {
                            const a = a0 + (a1 - a0) * k / 9;
                            x.strokeStyle = l[i].isOccupied && k < 6 ? (on ? hot : c) : Qt.rgba(1, 1, 1, 0.15);
                            x.lineWidth = 2; x.beginPath();
                            x.moveTo(cx + Math.cos(a) * 98, cy + Math.sin(a) * 98); x.lineTo(cx + Math.cos(a) * 108, cy + Math.sin(a) * 108); x.stroke();
                        }
                    }
                    x.strokeStyle = Qt.rgba(1, 1, 1, 0.25); x.lineWidth = 1; x.beginPath(); x.arc(cx, cy, 165, 0, 2 * Math.PI); x.stroke();
                }
            }
            MText { anchors.centerIn: parent; anchors.verticalCenterOffset: -10; text: hud.list[hud.act] ? String(hud.list[hud.act].idx).padStart(2, "0") : ""; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 72; color: Theme.ink }
            MText { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height / 2 + 34; raw: hud.word(hud.list[hud.act]); maxLength: 20; font.family: Theme.micro; font.pixelSize: 13; color: Theme.accent }
        }

        // wall: the name repeated in a tilted wall, your row lit
        WordWall {
            visible: hud.look === "wall"
            anchors.centerIn: parent
            width: parent.width * 1.3; height: parent.height * 0.8
            word: hud.word(hud.list[hud.act]) + " " + hud.twin(hud.list[hud.act])
            rows: 5; lit: 2
            size: Math.min(110, parent.height * 0.1)
            tilt: -10
            opacity: deck.grow
        }

        // stack: slanted slabs, the workspace before and after yours above and below
        Column {
            visible: hud.look === "stack"
            anchors.centerIn: parent
            spacing: 10
            Repeater {
                model: hud.look === "stack" ? [-1, 0, 1] : []
                Rectangle {
                    required property int modelData
                    readonly property var w: hud.list[hud.act + modelData]
                    readonly property bool on: modelData === 0
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.horizontalCenterOffset: -modelData * 40 + (on ? (1 - deck.grow) * 300 : 0)
                    visible: !!w
                    width: on ? 760 : 520; height: on ? 130 : 46
                    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.25, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                    color: on ? Theme.main : Qt.alpha(Theme.bg, 0.8)
                    border.color: Qt.alpha(Theme.main, 0.6); border.width: on ? 0 : 1
                    MText {
                        x: 24; anchors.verticalCenter: parent.verticalCenter
                        raw: parent.w ? (parent.on ? String(parent.w.idx).padStart(2, "0") + " " + hud.word(parent.w)
                                                   : String(parent.w.idx).padStart(2, "0") + " // " + hud.word(parent.w)) : ""
                        maxLength: 40
                        font.family: parent.on ? Theme.headline : Theme.micro
                        font.weight: parent.on ? Font.Black : Font.Normal
                        font.pixelSize: parent.on ? 84 : 16
                        font.variableAxes: ({ "wdth": 125 })
                        color: parent.on ? Theme.bg : Theme.main
                    }
                    MText {
                        visible: parent.on
                        anchors { right: parent.right; rightMargin: -110; verticalCenter: parent.verticalCenter }
                        text: hud.twin(parent.w); font.family: Theme.kanji; font.pixelSize: 56; color: Theme.accent
                    }
                }
            }
        }
        Scanlines { anchors.fill: parent; strength: 0.1 }
    }
}
