import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components

// Volume as an ammo counter: the number, twenty rounds, what it plays through. Scroll changes it,
// click mutes, right click opens the mixer.
KitBase {
    id: root
    readonly property int v: Math.round(Audio.volume * 100)
    art: Qt.size(440, 108); lean: opt("lean", -22); clickable: true
    Rectangle { x: 20; width: 420; height: 2; color: Qt.alpha(Theme.ink, 0.4) }
    Micro { x: 20; y: 4; width: 420; horizontalAlignment: Text.AlignRight; raw: (Audio.ready ? Audio.deviceName : "NO SOUND DEVICE") + (Audio.micMuted ? " · MIC OFF" : ""); maxLength: 48; font.pixelSize: 12; color: Qt.alpha(Theme.ink, 0.6) }
    Rectangle {
        x: 20; y: 24; width: 420; height: 56; color: Qt.alpha(Theme.bg, 0.65)
        Rectangle { y: 53; width: 420; height: 3; color: Audio.muted ? Theme.alarm : root.tone }
        Micro { id: num; x: 14; y: 6; text: Audio.muted ? "--" : root.v; font.pixelSize: 36 }
        Micro { x: num.x + num.width + 10; y: 20; text: Math.round(Audio.maxVolume * 100); font.pixelSize: 20; color: Qt.alpha(Theme.ink, 0.5) }
        Row {
            x: 140; y: 16; spacing: 3
            Repeater { model: 20; Rectangle { required property int index; width: 7; height: 22; color: Qt.alpha(Theme.ink, !Audio.muted && index < root.v / 5 ? 1 : 0.2) } }
        }
        Icon { x: 362; y: 6; size: 42; name: Audio.muted ? "mute" : "phones"; stroke: 2.4 }
    }
    Plus { x: 430; y: 98 }
    Keycap { x: 20; y: 86; text: "MUTE"; onClicked: Audio.toggleMute() }
    Keycap { x: 70; y: 86; text: "MIC"; onClicked: Audio.toggleMic() }
    MouseArea {
        y: 24; width: 440; height: 56; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor
        onClicked: e => { if (e.button === Qt.RightButton) { if (root.panels) root.panels.mixer.toggle(); } else Audio.toggleMute(); }
        onWheel: e => Audio.step(e.angleDelta.y > 0 ? 0.05 : -0.05)
    }
}
