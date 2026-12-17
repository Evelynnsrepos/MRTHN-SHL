import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// BREAKING: when a critical message gets through, an orange flood takes the focused screen for a
// moment and a black band runs the summary as huge looping caps, the CJK word for urgent cut in
// between. Clicks pass straight through, and it is full intensity only; the popup card stays as usual.
PanelWindow {
    id: root
    property string text: ""
    property bool live: false
    // Shown on the focused screen, then held there while visible (see Compositor.panelScreen).
    property var pinnedScreen: null
    onVisibleChanged: pinnedScreen = visible ? screen : null
    screen: Compositor.panelScreen(pinnedScreen)
    visible: live || flood.level > 0
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "mrthn-breaking"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}                         // never takes a click

    Connections {
        target: Notifs
        function onBreaking(entry) {
            if (!Theme.glitchOn || !Config.screens.breaking || !entry) return;
            root.text = (entry.summary || entry.app || "PRIORITY").toUpperCase().slice(0, 60);
            root.live = true;
            flood.flood(260);
            band.play(320);
            hold.restart();
        }
    }
    Timer { id: hold; interval: Config.timings.breaking; onTriggered: { root.live = false; flood.drain(260); } }

    Flood { id: flood; anchors.fill: parent; color: "#FF4A10"; dir: "up"; opacity: 0.92 }
    MarkGrid { anchors.fill: parent; visible: flood.level > 0.9; color: Theme.palette.void; opacity: 0.25 }
    Draw {
        id: band
        y: parent.height * 0.35; width: parent.width; height: Math.min(200, parent.height * 0.18)
        from: "left"; progress: 0
        color: Theme.palette.void
        visible: flood.level > 0
        Marquee {
            anchors.fill: parent
            text: root.text
            twin: "紧急"
            size: parent.height * 0.82
            color: "#FF4A10"
        }
    }
    // framed circles in two corners, as in the video's news frames
    Repeater {
        model: [[0.06, 0.12], [0.9, 0.78]]
        Rectangle {
            required property var modelData
            visible: flood.level > 0.9
            x: root.width * modelData[0]; y: root.height * modelData[1]
            width: 64; height: 64; color: "transparent"; border.color: Theme.palette.void; border.width: 2
            Rectangle { anchors.centerIn: parent; width: 40; height: 40; radius: 20; color: "transparent"; border.color: Theme.palette.void; border.width: 2 }
        }
    }
}
