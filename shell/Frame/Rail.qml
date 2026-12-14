import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import qs.Theme
import qs.Services
import qs.Components
import "../Services/sys.js" as SysJs

// The full telemetry rail: big live numbers with two-minute traces. Only while an overview is up
// (the shell's or niri's own), so everyday use keeps the slim line. Setting: screens.rail.
PanelWindow {
    id: root
    required property var frame
    screen: frame.screen
    readonly property bool want: Config.screens.rail && (Compositor.overviewOpen || (!!frame.panels && !!frame.panels.overview && frame.panels.overview.open))
    property bool shown: false
    // shown a moment after the overview opens, so its surface maps above the overview's
    onWantChanged: if (want) showLater.restart(); else hideLater.restart()
    Timer { id: showLater; interval: 60; onTriggered: if (root.want) root.shown = true }
    Timer { id: hideLater; interval: Theme.dur(Theme.tBase); onTriggered: if (!root.want) root.shown = false }
    visible: shown
    anchors { left: true; right: true; bottom: true }
    implicitHeight: 96
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "mrthn-rail"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property var player: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0] || null
    readonly property var n: Sys.nets[0] || null
    Component.onCompleted: Sys.watching++
    Component.onDestruction: Sys.watching--

    Rectangle {
        id: body
        width: parent.width; height: parent.height
        y: root.want && root.shown ? 0 : height
        Behavior on y { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic } }
        color: Theme.bg
        Rectangle { width: parent.width; height: 1; color: Qt.alpha(Theme.ink, 0.15) }

        Row {
            anchors.fill: parent
            Cell {
                width: 280
                head: "AUDIO" + (root.player && root.player.identity ? " · " + root.player.identity.toUpperCase() : "")
                MText { y: 30; x: 16; width: 250; raw: root.player ? root.player.trackTitle || "UNTITLED" : "NO CARRIER"; maxLength: 80; font.family: Theme.headline; font.weight: Font.Bold; font.pixelSize: 17 }
                MText { y: 54; x: 16; width: 250; raw: root.player ? root.player.trackArtist || "" : ""; maxLength: 80; font.family: Theme.micro; font.pixelSize: 11; color: Qt.alpha(Theme.ink, 0.5) }
                Rectangle {
                    x: 16; y: 78; width: 248; height: 3; color: Qt.alpha(Theme.ink, 0.12)
                    Rectangle { height: parent.height; color: Theme.ink; width: root.player && root.player.length > 0 ? parent.width * Math.min(1, root.player.position / root.player.length) : 0 }
                }
            }
            Cell { width: (root.width - 280 - 260) / 3; head: "CPU"; side: Sys.temp >= 0 ? Sys.temp + "°C" : ""; value: Sys.cpu; unit: "%"; trace: Sys.cpuHist; tone: Sys.cpu >= 90 ? Theme.alarm : Theme.main }
            Cell { width: (root.width - 280 - 260) / 3; head: "GPU"; value: Sys.gpu >= 0 ? Sys.gpu : "—"; unit: Sys.gpu >= 0 ? "%" : ""; trace: Sys.gpuHist; tone: Theme.ink }
            Cell { width: (root.width - 280 - 260) / 3; head: "NET ↓"; side: root.n ? root.n.name.toUpperCase() : ""; value: root.n ? SysJs.human(root.n.rx).replace(/[A-Z]$/, "") : "—"; unit: root.n ? SysJs.human(root.n.rx).replace(/^[\d.]+/, "").replace(/B$/, "") + "B/s" : ""; trace: Sys.netHist; max: 0; tone: Qt.alpha(Theme.ink, 0.5) }
            Cell {
                width: 260; head: "SESSION"
                MText { y: 28; x: 16; text: Sys.uptime + "H UP"; font.family: Theme.headline; font.pixelSize: 28 }
                MText { y: 66; x: 16; text: "MEM " + Sys.mem + "% · VOL " + Math.round(Audio.volume * 100) + (Audio.micMuted ? " · MIC OFF" : ""); font.family: Theme.micro; font.pixelSize: 11; color: Qt.alpha(Theme.ink, 0.5) }
            }
        }
    }

    component Cell: Item {
        id: cell
        property string head
        property string side
        property var value
        property string unit
        property var trace: null
        property real max: 100
        property color tone: Theme.main
        height: parent.height
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Qt.alpha(Theme.ink, 0.08) }
        MText { x: 16; y: 12; text: cell.head; font.family: Theme.micro; font.pixelSize: 11; color: Qt.alpha(Theme.ink, 0.45) }
        MText { anchors.right: parent.right; anchors.rightMargin: 16; y: 12; text: cell.side; font.family: Theme.micro; font.pixelSize: 11; color: Qt.alpha(Theme.ink, 0.45) }
        MText { id: big; visible: cell.value !== undefined; x: 16; y: 34; text: String(cell.value); font.family: Theme.headline; font.pixelSize: 40 }
        MText { visible: big.visible; anchors.left: big.right; anchors.baseline: big.baseline; text: cell.unit; font.family: Theme.headline; font.pixelSize: 16 }
        Spark {
            visible: !!cell.trace
            anchors { right: parent.right; rightMargin: 16; bottom: parent.bottom; bottomMargin: 16 }
            width: cell.width * 0.55; height: 40
            values: cell.trace || []
            max: cell.max
            color: cell.tone
        }
    }
}
