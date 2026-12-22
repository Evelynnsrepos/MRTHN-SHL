import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell.Networking

// A narrow rail of switches; the one under the pointer slides its name and state out over whatever
// is beside it. Click switches.
KitBase {
    id: root
    property int at: 2
    readonly property var list: [
        { icon: "wifi", t: "Wi-Fi", on: Networking.wifiEnabled, go: () => Networking.wifiEnabled = !Networking.wifiEnabled },
        { icon: Audio.muted ? "mute" : "sound", t: "Sound", on: !Audio.muted, go: () => Audio.toggleMute() },
        { icon: "quiet", t: "Quiet mode", on: Notifs.dnd, go: () => Notifs.dnd = !Notifs.dnd },
        { icon: "mic", t: "Microphone", on: !Audio.micMuted, go: () => Audio.toggleMic() },
        { icon: "night", t: "Night light", on: Display.nightOn, go: () => Display.cycleNight() },
        { icon: "wake", t: "Stay awake", on: Idle.keepAwake, go: () => Idle.keepAwake = !Idle.keepAwake }]
    art: Qt.size(290, 312); clickable: true
    Rectangle { width: 52; height: 312; color: Qt.alpha(Theme.bg, 0.94) }
    Repeater {
        model: root.list.length
        Rectangle {
            id: row
            required property int index
            readonly property var e: root.list[index]
            readonly property bool hot: root.at === index
            y: index * 52; height: 52; width: hot ? Math.max(200, t.implicitWidth + 140) : 52; clip: true
            color: hot ? Theme.ink : "transparent"
            Behavior on width { NumberAnimation { duration: Theme.dur(Theme.tFast); easing.type: Easing.OutCubic } }
            Icon { x: 14; y: 14; name: row.e.icon; color: row.hot ? Theme.bg : row.e.on ? root.tone : Qt.alpha(Theme.ink, 0.55) }
            Word { id: t; x: 60; visible: row.hot; anchors.verticalCenter: parent.verticalCenter; text: row.e.t; font.pixelSize: 16; color: Theme.bg }
            Tag { x: t.x + t.width + 14; visible: row.hot; anchors.verticalCenter: parent.verticalCenter; size: 13; text: row.e.on ? "ON" : "OFF"; color: row.e.on ? root.tone : Qt.alpha(Theme.bg, 0.3); ink: row.e.on ? root.onTone : Theme.bg }
            MouseArea { width: 52; height: 52; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: root.at = row.index; onClicked: row.e.go() }
        }
    }
}
