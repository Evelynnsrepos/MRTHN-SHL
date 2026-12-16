import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components

// Privacy mode is armed: a red line around every monitor and a SIGNAL SEALED tag on its top edge,
// above windows (fullscreen too) and never in the way of a click. BREACH (VPN dropped) blinks.
Variants {
    model: Quickshell.screens
    PanelWindow {
        id: win
        required property var modelData
        screen: modelData
        readonly property real level: Privacy.armed ? 1 : 0
        property real shown: level
        Behavior on shown { NumberAnimation { duration: Theme.tSlow; easing.type: Easing.OutCubic } }
        visible: shown > 0
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "mrthn-sealed"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}

        Item {
            anchors.fill: parent
            opacity: win.shown
            SequentialAnimation on opacity {
                running: Privacy.breach
                loops: Animation.Infinite
                alwaysRunToEnd: true
                NumberAnimation { to: 0.25; duration: 420 }
                NumberAnimation { to: 1; duration: 420 }
            }
            Rectangle {
                anchors.fill: parent
                color: "transparent"
                border.color: Theme.alarm
                border.width: 3
            }
            Rectangle {
                id: tag
                anchors.horizontalCenter: parent.horizontalCenter
                y: 0
                width: words.implicitWidth + 28
                height: words.implicitHeight + 8
                color: Theme.alarm
                MText {
                    id: words
                    anchors.centerIn: parent
                    raw: Privacy.breach ? "NO TUNNEL // ALL TRAFFIC HELD // CONNECT YOUR VPN" : "SIGNAL SEALED // " + (Privacy.provider || "VPN").toUpperCase() + " ONLY"
                    font.family: Theme.micro
                    font.pixelSize: 12
                    font.letterSpacing: 2
                    color: Theme.palette.void
                }
            }
        }
    }
}
