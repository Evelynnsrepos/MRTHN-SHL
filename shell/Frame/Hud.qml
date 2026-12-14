import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// Workspace-switch HUD: a band sweeps across the screen carrying the new name.
// Off with "screens.hud": false; held for "timings.hud" ms.
PanelWindow {
    id: hud
    required property var frame
    readonly property var root: frame
    property bool ready: false          // not on startup
    function flash() {
        if (!ready || !Theme.motionOn || Perf.running || !Config.screens.hud || Compositor.boardOpen) return;
        hudText.text = root.activeWs ? (root.activeWs.name || "Sector").toUpperCase() : "";
        band.show(Theme.tBase);
        idxIn.restart();
        hold.restart();
    }
    // the number rolls from the old sector to the new one once the strip is across
    property string idx: "00"
    Timer { id: idxIn; interval: Theme.dur(Theme.tBase); onTriggered: hud.idx = root.activeWs ? String(root.activeWs.idx).padStart(2, "0") : "00" }
    Timer { running: true; interval: 1500; onTriggered: { hud.idx = root.activeWs ? String(root.activeWs.idx).padStart(2, "0") : "00"; hud.ready = true; } }
    Timer { id: hold; interval: Config.timings.hud; onTriggered: band.hide(Theme.tBase) }

    screen: root.screen
    visible: band.progress > 0
    anchors { left: true; right: true }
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
}
