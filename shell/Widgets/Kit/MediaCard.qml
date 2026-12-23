import QtQuick
import qs.Widgets.Kit
import Quickshell.Services.Mpris
import qs.Theme
import qs.Components
import "../../Services/notifs.js" as NotifsJs

// MEDIA: any MPRIS player (Spotify, mpv, browsers…): art, title, artist, controls, a stepped progress
// bar. With several players, the chip on the right cycles which one is shown.
KitBase {
    id: root
    property int pick: -1                       // -1 = the playing one
    readonly property var players: Mpris.players.values
    readonly property var player: pick >= 0 && pick < players.length ? players[pick] : (players.find(p => p.isPlaying) || players[0] || null)
    title: "MEDIA // " + (player ? (player.identity || "PLAYER").toUpperCase().slice(0, 20) : "NO CARRIER")
    note: players.length > 1 ? "MPRIS · " + players.length + " PLAYERS" : ""
    bodyHeight: 150
    Timer { running: !!root.player && root.player.isPlaying && root.visible; interval: 1000; repeat: true; onTriggered: root.player.positionChanged() }
    Rectangle {
        id: art
        width: 120; height: 120
        color: root.player ? root.tone : Qt.alpha(Theme.ink, 0.06)
        MText { visible: !root.player; anchors.centerIn: parent; text: "NO CARRIER"; font.family: Theme.micro; font.pixelSize: 10; color: root.tone }
        Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; source: root.player ? NotifsJs.safeImage(root.player.trackArtUrl) : ""; asynchronous: true }
    }
    Column {
        anchors { left: art.right; leftMargin: 16; right: parent.right; top: art.top }
        spacing: 4
        MText { width: parent.width; raw: root.player ? (root.player.trackTitle || "UNTITLED").toUpperCase() : "—"; maxLength: 80; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 20; color: Theme.ink }
        MText { width: parent.width; raw: root.player ? (root.player.trackArtist || "").toUpperCase() : ""; maxLength: 80; color: Qt.alpha(Theme.ink, 0.75) }
        MText { width: parent.width; raw: root.player ? (root.player.trackAlbum || "").toUpperCase() : ""; maxLength: 80; font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.45) }
        Item { width: 1; height: 8 }
        Row {
            spacing: 6
            visible: !!root.player
            Chip { tone: root.tone; label: "◂◂"; onClicked: if (root.player && root.player.canGoPrevious) root.player.previous() }
            Chip { tone: root.tone; label: root.player && root.player.isPlaying ? "PAUSE" : "PLAY"; selected: !!root.player && root.player.isPlaying; onClicked: if (root.player && root.player.canTogglePlaying) root.player.togglePlaying() }
            Chip { tone: root.tone; label: "▸▸"; onClicked: if (root.player && root.player.canGoNext) root.player.next() }
            Chip { tone: root.tone; visible: root.players.length > 1; label: "⇄"; onClicked: root.pick = (root.players.indexOf(root.player) + 1) % root.players.length }
        }
    }
    Rectangle {
        y: 132; width: parent.width; height: 3
        color: Qt.alpha(Theme.ink, 0.15)
        Rectangle {
            height: 3
            width: root.player && root.player.length > 0 ? parent.width * Math.min(1, root.player.position / root.player.length) : 0
            color: root.tone
        }
        MouseArea {
            anchors { fill: parent; topMargin: -6; bottomMargin: -6 }
            enabled: !!root.player && root.player.canSeek && root.player.length > 0
            onClicked: m => root.player.position = root.player.length * m.x / width
        }
    }
    MText {
        y: 138
        text: root.player ? fmt(root.player.position) + " / " + fmt(root.player.length) : ""
        font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.5)
        function fmt(s) { s = Math.max(0, Math.floor(s || 0)); return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0"); }
    }
}
