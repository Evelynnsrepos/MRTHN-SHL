import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// Phase-0 test bar: the first real panel, used to measure the cost of the effects on every
// monitor. Becomes the phase-1 bar. Animations run only during `perf start` or on events.
PanelWindow {
    id: root
    required property var modelData
    screen: modelData
    readonly property string output: modelData.name

    anchors { top: true; left: true; right: true }
    implicitHeight: 34
    color: "transparent"
    WlrLayershell.namespace: "mrthn-bar"
    WlrLayershell.layer: WlrLayer.Top

    Glitch {
        id: glitch
        anchors.fill: parent

        Rectangle { anchors.fill: parent; color: Theme.bg }

        Row {
            id: left
            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 10
            Headline { text: "MRTHN"; font.pixelSize: 16; color: Theme.main; anchors.verticalCenter: parent.verticalCenter }
            Row {
                spacing: 4
                anchors.verticalCenter: parent.verticalCenter
                Repeater {
                    model: Compositor.workspacesFor(root.output)
                    Rectangle {
                        required property var modelData
                        width: 12; height: 12
                        color: modelData.isActive ? Theme.main : (modelData.isOccupied ? Qt.alpha(Theme.ink, 0.55) : "transparent")
                        border.color: modelData.isUrgent ? Theme.alarm : Theme.main
                        border.width: 1
                        MouseArea { anchors.fill: parent; onClicked: Compositor.focusWorkspace(parent.modelData) }
                    }
                }
            }
        }

        MText {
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
            PixelDissolve {
                id: tag
                width: tagText.implicitWidth + 12; height: 20
                anchors.verticalCenter: parent.verticalCenter
                Rectangle { anchors.fill: parent; color: Theme.main }
                MText { id: tagText; anchors.centerIn: parent; text: Perf.running ? "PERF TEST" : root.output; font.family: Theme.micro; font.pixelSize: 11; color: Theme.bg }
            }
            RingMeter { id: ring; width: 28; height: 28; value: 0.26; anchors.verticalCenter: parent.verticalCenter }
            ScrambleText {
                id: clock
                anchors.verticalCenter: parent.verticalCenter
                font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 15
                color: Theme.ink
                target: Qt.formatDateTime(sysClock.date, "'YR' yyyy  hh:mm")
            }
        }
    }

    Scanlines { id: perfProbe; property real hz: Compositor.refreshHz[root.output] || 0; anchors.fill: parent; strength: 0.18 }

    SystemClock { id: sysClock; precision: SystemClock.Minutes }

    // Perf mode: fire every effect on a loop and record frame times.
    Timer {
        interval: 1200; repeat: true; running: Perf.running
        onTriggered: { tag.replay(); glitch.hit(); ring.value = Math.random(); clock.play(); }
    }
    FrameAnimation {
        running: Perf.running
        onTriggered: Perf.record(root.output, frameTime, perfProbe.hz)
    }
}
