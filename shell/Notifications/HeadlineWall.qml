import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components

// screens.toast "headline": the newest message set as large as the screen on a wall of color, behind
// your windows, for as long as its pop-up stays.
PanelWindow {
    id: root
    property var pinnedScreen: null
    onVisibleChanged: pinnedScreen = visible ? screen : null
    screen: Compositor.panelScreen(pinnedScreen)
    readonly property var n: Notifs.popups.length ? Notifs.popups[Notifs.popups.length - 1] : null
    readonly property var e: n ? Notifs.entryFor(n) : null
    visible: Config.screens.toast === "headline" && !!n
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: e && e.urgency === 2 ? Theme.alarm : Theme.main
    mask: Region {}
    WlrLayershell.namespace: "mrthn-headline"
    WlrLayershell.layer: WlrLayer.Bottom
    Word {
        anchors { fill: parent; margins: 24; topMargin: 50 }
        raw: root.e ? root.e.summary : ""; maxLength: 60
        wrapMode: Text.Wrap; fontSizeMode: Text.Fit; minimumPixelSize: 60; font.pixelSize: height * 0.42; lineHeight: 0.82; font.letterSpacing: -height * 0.01
        color: Theme.bg
    }
}
