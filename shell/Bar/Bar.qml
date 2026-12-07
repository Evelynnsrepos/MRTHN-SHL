import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// Per-monitor bar. Narrow (portrait) monitors drop the window title.
// Effects only run on events (workspace change, new notification) or during `perf start`.
PanelWindow {
    id: root
    required property var modelData
    screen: modelData
    readonly property string output: modelData.name
    readonly property bool narrow: width < 1300
    property var history   // the History panel, set by shell.qml

    anchors { top: true; left: true; right: true }
    implicitHeight: 34
    color: "transparent"
    WlrLayershell.namespace: "mrthn-bar"
    WlrLayershell.layer: WlrLayer.Top

    readonly property var workspaces: Compositor.workspacesFor(output)
    readonly property int activeIdx: {
        const w = workspaces.find(w => w.isActive);
        return w ? w.idx : -1;
    }
    onActiveIdxChanged: if (activeIdx >= 0) glitch.hit()

    Glitch {
        id: glitch
        anchors.fill: parent

        Rectangle { anchors.fill: parent; color: Theme.bg }
        Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: Qt.alpha(Theme.main, 0.5) }

        Row {
            id: left
            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 10
            Headline { text: "MRTHN"; font.pixelSize: 16; color: Theme.main; anchors.verticalCenter: parent.verticalCenter }
            Row {
                spacing: 4
                anchors.verticalCenter: parent.verticalCenter
                Repeater {
                    model: root.workspaces
                    Rectangle {
                        required property var modelData
                        width: modelData.isActive ? 22 : 12; height: 12
                        color: modelData.isActive ? Theme.main : (modelData.isOccupied ? Qt.alpha(Theme.ink, 0.55) : "transparent")
                        border.color: modelData.isUrgent ? Theme.alarm : Theme.main
                        border.width: 1
                        Behavior on width { NumberAnimation { duration: Theme.dur(120) } }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Compositor.focusWorkspace(parent.modelData) }
                    }
                }
            }
            MText {
                anchors.verticalCenter: parent.verticalCenter
                readonly property var active: root.workspaces.find(w => w.isActive)
                raw: active && active.name ? active.name.toUpperCase() : ""
                maxLength: 24
                font.family: Theme.micro; font.pixelSize: 11
                color: Theme.main
            }
        }

        MText {
            visible: !root.narrow
            anchors { left: left.right; leftMargin: 16; right: right.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
            raw: Compositor.focusedTitle
            maxLength: 160
            color: Qt.alpha(Theme.ink, 0.8)
            horizontalAlignment: Text.AlignHCenter
        }

        Row {
            id: right
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 10

            // System tray
            Row {
                spacing: 6
                anchors.verticalCenter: parent.verticalCenter
                Repeater {
                    model: SystemTray.items
                    IconImage {
                        id: trayIcon
                        required property var modelData
                        implicitSize: 16
                        source: modelData.icon
                        asynchronous: true
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                const item = trayIcon.modelData;
                                if (mouse.button === Qt.MiddleButton) item.secondaryActivate();
                                else if (mouse.button === Qt.RightButton || item.onlyMenu) {
                                    if (item.hasMenu) {
                                        const p = trayIcon.mapToItem(null, 0, trayIcon.height + 6);
                                        item.display(root, p.x, p.y);
                                    }
                                } else item.activate();
                            }
                            onWheel: wheel => trayIcon.modelData.scroll(wheel.angleDelta.y / 120, false)
                        }
                    }
                }
            }

            Chip {
                anchors.verticalCenter: parent.verticalCenter
                visible: Compositor.keyboardLayout !== ""
                label: Compositor.keyboardLayout.toUpperCase().slice(0, 12)
                onClicked: Compositor.nextKeyboardLayout()
            }

            // Volume: scroll to change, click to mute
            Chip {
                id: vol
                anchors.verticalCenter: parent.verticalCenter
                visible: Audio.ready
                tone: Audio.muted ? Theme.alarm : Theme.main
                label: Audio.muted ? "MUTE" : "VOL " + String(Math.round(Audio.volume * 100)).padStart(3, "0")
                onClicked: Audio.toggleMute()
                WheelHandler { onWheel: e => Audio.step(e.angleDelta.y > 0 ? 0.05 : -0.05) }
            }

            Chip {
                anchors.verticalCenter: parent.verticalCenter
                visible: Audio.micMuted
                tone: Theme.alarm
                label: "MIC OFF"
                onClicked: Audio.toggleMic()
            }

            // Notifications: count of unread, click opens history
            PixelDissolve {
                id: tag
                anchors.verticalCenter: parent.verticalCenter
                width: tagChip.implicitWidth; height: tagChip.implicitHeight
                Chip {
                    id: tagChip
                    tone: Notifs.dnd ? Qt.alpha(Theme.ink, 0.5) : Theme.main
                    selected: Notifs.unread > 0
                    label: Perf.running ? "PERF TEST" : (Notifs.dnd ? "DND" : "MSG " + String(Notifs.unread).padStart(2, "0"))
                    onClicked: if (root.history) root.history.open = !root.history.open
                }
                Connections {
                    target: Notifs
                    function onUnreadChanged() { if (Notifs.unread > 0) tag.replay(); }
                }
            }

            ScrambleText {
                id: clock
                anchors.verticalCenter: parent.verticalCenter
                font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 15
                color: Theme.ink
                target: Qt.formatDateTime(sysClock.date, root.narrow ? "hh:mm" : "'YR' yyyy  hh:mm")
            }
        }
    }

    Scanlines { id: perfProbe; property real hz: Compositor.refreshHz[root.output] || 0; anchors.fill: parent; strength: 0.18 }

    SystemClock { id: sysClock; precision: SystemClock.Minutes }

    // Perf mode: fire every effect on a loop and record frame times.
    Timer {
        interval: 1200; repeat: true; running: Perf.running
        onTriggered: { tag.replay(); glitch.hit(); clock.play(); }
    }
    FrameAnimation {
        running: Perf.running
        onTriggered: Perf.record(root.output, frameTime, perfProbe.hz)
    }
}
