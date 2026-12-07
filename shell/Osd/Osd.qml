import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// Volume / mic OSD: a ring on a black disc with the state printed sideways, dissolving in on the
// focused monitor and out after 1.5 s.
// Click-through (empty input region) so it never steals a click.
PanelWindow {
    id: root
    property string kind: "volume"
    readonly property color tone: (kind === "mic" ? Audio.micMuted : Audio.muted) ? Theme.alarm : Theme.main
    screen: Quickshell.screens.find(s => s.name === Compositor.focusedOutput) || Quickshell.screens[0]
    visible: dissolve.progress > 0 && Config.screens.osd.position !== "off"
    anchors.bottom: Config.screens.osd.position === "bottom"
    anchors.top: Config.screens.osd.position === "top"
    margins.bottom: 110
    margins.top: 110
    implicitWidth: 340
    implicitHeight: 150
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    WlrLayershell.namespace: "mrthn-osd"
    WlrLayershell.layer: WlrLayer.Overlay

    function show(what) {
        kind = what;
        if (dissolve.progress < 1) dissolve.show();
        if (Theme.glitchOn && !hideTimer.running) glitch.hit();
        hideTimer.restart();
    }

    Connections {
        target: Audio
        function onChanged(what) { root.show(what); }
    }

    Timer { id: hideTimer; interval: Config.timings.osd; onTriggered: dissolve.hide() }

    Glitch {
        id: glitch
        anchors.fill: parent
        PixelDissolve {
            id: dissolve
            anchors.fill: parent
            progress: 0
            block: 8

            // a black disc with the ring, the level as a sideways word beside it
            Rectangle {
                id: disc
                width: 132; height: 132; radius: 66
                anchors.verticalCenter: parent.verticalCenter
                x: 40
                color: Theme.bg
                border.color: Qt.alpha(root.tone, 0.4)
                RingMeter {
                    anchors { fill: parent; margins: 10 }
                    color: root.tone
                    value: root.kind === "mic" ? (Audio.micMuted ? 0 : 1) : Audio.volume
                    label: root.kind === "mic" ? "INPUT" : "OUTPUT"
                }
            }
            Item {
                anchors { left: parent.left; verticalCenter: disc.verticalCenter }
                width: 32; height: side.implicitWidth
                Headline {
                    id: side
                    anchors.centerIn: parent
                    rotation: -90
                    text: root.kind === "mic" ? (Audio.micMuted ? "Mic off" : "Mic live") : (Audio.muted ? "Muted" : "Audio")
                    font.pixelSize: 26
                    color: root.tone
                }
            }
            Column {
                anchors { left: disc.right; leftMargin: 14; right: parent.right; verticalCenter: disc.verticalCenter }
                spacing: 6
                MText {
                    raw: root.kind === "mic" ? "INPUT // 输入" : Audio.deviceName.toUpperCase()
                    maxLength: 40
                    width: parent.width
                    font.family: Theme.micro; font.pixelSize: 10
                    style: Text.Outline; styleColor: Theme.bg
                }
                Column {
                    spacing: 2
                    visible: root.kind === "volume"
                    Repeater {
                        model: 10
                        Rectangle {
                            required property int index
                            width: 30 + (9 - index) * 6; height: 5
                            color: (9 - index) < Math.round(Audio.volume * 10) ? root.tone : Qt.alpha(Theme.ink, 0.15)
                        }
                    }
                }
            }
        }
    }
}
