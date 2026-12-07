import QtQuick
import qs.Widgets
import Quickshell.Services.Mpris
import qs.Theme
import qs.Components

// Now playing from any MPRIS player (Spotify, mpv, browsers…): "▶ TITLE — ARTIST".
// Click play/pause, wheel next/previous. Hidden when nothing plays unless option always is true.
// Option: width (max px, default 320). Vertical edges show only the play state.
WidgetBase {
    id: root
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0] || null
    show: !!player || opt("always", false)
    implicitWidth: vertical ? thick - 12 : Math.min(root.opt("width", 320), row.implicitWidth)
    implicitHeight: vertical ? thick - 12 : row.implicitHeight
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        MText { text: root.player && root.player.isPlaying ? "▶" : "Ⅱ"; color: Theme.main; font.pixelSize: 12 }
        MText {
            visible: !root.vertical
            width: Math.min(implicitWidth, root.opt("width", 320) - 24)
            raw: root.player ? ((root.player.trackTitle || "UNTITLED") + (root.player.trackArtist ? " — " + root.player.trackArtist : "")).toUpperCase() : "NO CARRIER"
            maxLength: 120
            font.family: Theme.micro; font.pixelSize: 11
            color: Theme.ink
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: if (root.player && root.player.canTogglePlaying) root.player.togglePlaying()
        onWheel: w => { if (!root.player) return; if (w.angleDelta.y < 0 && root.player.canGoNext) root.player.next(); else if (w.angleDelta.y > 0 && root.player.canGoPrevious) root.player.previous(); }
    }
}
