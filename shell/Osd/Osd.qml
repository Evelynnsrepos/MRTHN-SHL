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
    readonly property bool bright: kind === "brightness"
    readonly property color tone: bright ? Theme.accent : (kind === "mic" ? Audio.micMuted : Audio.muted) ? Theme.alarm : Theme.main
    readonly property real level: bright ? Display.osdValue : Audio.volume
    // Shown on the focused screen, then held there while visible (see Compositor.panelScreen).
    property var pinnedScreen: null
    onVisibleChanged: pinnedScreen = visible ? screen : null
    screen: Compositor.panelScreen(pinnedScreen)
    visible: dissolve.progress > 0 && Config.screens.osd.position !== "off"
    // screens.meter: disc (below) or one of OsdLook's. ammo sits in the right corner, ring on the right edge
    readonly property string look: Config.screens.meter
    anchors.bottom: look !== "ring" && Config.screens.osd.position === "bottom"
    anchors.top: look !== "ring" && Config.screens.osd.position === "top"
    anchors.right: look === "ring" || look === "ammo"
    margins.bottom: look === "ammo" ? 60 : 110
    margins.top: look === "ammo" ? 60 : 110
    implicitWidth: look === "disc" ? 340 : other.implicitWidth
    implicitHeight: look === "disc" ? 150 : other.implicitHeight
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
    Connections {
        target: Display
        function onChanged(output, value) { root.show("brightness"); }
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

            OsdLook {
                id: other
                visible: root.look !== "disc"; look: root.look
                level: root.kind === "mic" ? 1 : root.level
                off: root.kind === "mic" ? Audio.micMuted : !root.bright && Audio.muted
                tone: root.tone
                icon: root.bright ? "wake" : root.kind === "mic" ? "mic" : Audio.muted ? "mute" : "sound"
                word: root.bright ? "BRIGHTNESS" : root.kind === "mic" ? "MICROPHONE" : Audio.deviceName
            }

            // a black disc with the ring, the level as a sideways word beside it
            Rectangle {
                id: disc
                visible: root.look === "disc"
                width: 132; height: 132; radius: 66
                anchors.verticalCenter: parent.verticalCenter
                x: 40
                color: Theme.bg
                border.color: Qt.alpha(root.tone, 0.4)
                RingMeter {
                    anchors { fill: parent; margins: 10 }
                    color: root.tone
                    value: root.kind === "mic" ? (Audio.micMuted ? 0 : 1) : root.level
                    label: root.kind === "mic" ? "INPUT" : root.bright ? "OPTICS" : "OUTPUT"
                }
            }
            Item {
                visible: disc.visible
                anchors { left: parent.left; verticalCenter: disc.verticalCenter }
                width: 32; height: side.implicitWidth
                Headline {
                    id: side
                    anchors.centerIn: parent
                    rotation: -90
                    text: root.bright ? "Light" : root.kind === "mic" ? (Audio.micMuted ? "Mic off" : "Mic live") : (Audio.muted ? "Muted" : "Audio")
                    font.pixelSize: 26
                    color: root.tone
                }
            }
            Column {
                visible: disc.visible
                anchors { left: disc.right; leftMargin: 14; right: parent.right; verticalCenter: disc.verticalCenter }
                spacing: 6
                MText {
                    raw: root.bright ? "BRIGHTNESS // " + Display.osdOutput + " // " + Math.round(Display.osdValue * 100) + "%" : root.kind === "mic" ? "INPUT // 输入" : Audio.deviceName.toUpperCase()
                    maxLength: 40
                    width: parent.width
                    font.family: Theme.micro; font.pixelSize: 10
                    style: Text.Outline; styleColor: Theme.bg
                }
                Column {
                    spacing: 2
                    visible: root.kind !== "mic"
                    Repeater {
                        model: 10
                        Rectangle {
                            required property int index
                            width: 30 + (9 - index) * 6; height: 5
                            color: (9 - index) < Math.round(root.level * 10) ? root.tone : Qt.alpha(Theme.ink, 0.15)
                        }
                    }
                }
            }
        }
    }
}
