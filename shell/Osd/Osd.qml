import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// Volume / mic OSD: a ring meter that dissolves in on the focused monitor and out after 1.5 s.
// Click-through (empty input region) so it never steals a click.
PanelWindow {
    id: root
    property string kind: "volume"
    readonly property color tone: (kind === "mic" ? Audio.micMuted : Audio.muted) ? Theme.alarm : Theme.main
    screen: Quickshell.screens.find(s => s.name === Compositor.focusedOutput) || Quickshell.screens[0]
    visible: dissolve.progress > 0
    anchors.bottom: true
    margins.bottom: 110
    implicitWidth: 300
    implicitHeight: 104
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

    Timer { id: hideTimer; interval: 1500; onTriggered: dissolve.hide() }

    Glitch {
        id: glitch
        anchors.fill: parent
        PixelDissolve {
            id: dissolve
            anchors.fill: parent
            progress: 0
            block: 8

            Rectangle {
                anchors.fill: parent
                color: root.tone
                Frame {
                    anchors { fill: parent; margins: 4 }
                    color: "#050507"
                    markColor: root.tone

                    RingMeter {
                        id: ring
                        x: 14; anchors.verticalCenter: parent.verticalCenter
                        width: 76; height: 76
                        color: root.tone
                        value: root.kind === "mic" ? (Audio.micMuted ? 0 : 1) : Audio.volume
                    }
                    Column {
                        anchors { left: ring.right; leftMargin: 16; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                        spacing: 4
                        Headline {
                            text: root.kind === "mic" ? (Audio.micMuted ? "Mic muted" : "Mic live") : (Audio.muted ? "Muted" : "Audio")
                            font.pixelSize: 24
                            color: root.tone
                        }
                        MText {
                            raw: root.kind === "mic" ? "INPUT // 输入" : Audio.deviceName.toUpperCase()
                            maxLength: 40
                            width: parent.width
                            font.family: Theme.micro; font.pixelSize: 10
                            color: "#F2F2EE"
                        }
                        // segmented level bar
                        Row {
                            spacing: 2
                            visible: root.kind === "volume"
                            Repeater {
                                model: 20
                                Rectangle {
                                    required property int index
                                    width: 7; height: 8
                                    color: index < Math.round(Audio.volume * 20) ? root.tone : Qt.alpha("#F2F2EE", 0.15)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
