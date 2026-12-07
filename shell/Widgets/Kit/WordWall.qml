import QtQuick
import qs.Widgets.Kit
import Quickshell.Services.Mpris
import qs.Theme
import qs.Components

// WORD // WALL: a word repeated in rows, tilted -15°, one row lit, the rows drifting sideways.
// The word is the playing song's title, else option text, else the active workspace name.
KitBase {
    id: root
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) || null
    readonly property string word: (player && player.trackTitle ? player.trackTitle : String(opt("text", "")) || (frame && frame.activeWs ? (frame.activeWs.name || "SECTOR") : "MRTHN")).toUpperCase().slice(0, 30)
    property real drift: 0
    title: ""
    bodyHeight: Math.round(width * 0.55)
    clip: true
    NumberAnimation on drift { running: Theme.motionOn && root.visible; from: 0; to: 1; duration: 12000; loops: Animation.Infinite }
    Item {
        anchors.fill: parent
        clip: true
        Column {
            anchors.centerIn: parent
            rotation: -15
            spacing: -4
            Repeater {
                model: 12
                MText {
                    required property int index
                    x: (index % 2 ? -1 : 1) * root.drift * 120 - 60
                    raw: (root.word + " ").repeat(6)
                    maxLength: 400
                    elide: Text.ElideNone
                    font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: Math.round(root.bodyHeight / 8)
                    font.variableAxes: ({ "wdth": 125 })
                    color: index === 6 ? Theme.main : Qt.alpha(Theme.ink, 0.12)
                }
            }
        }
    }
}
