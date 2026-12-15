import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.Theme
import qs.Components
import "../Services/notifs.js" as NotifsJs

// What is playing: art, title, artist, a progress line and the transport buttons. `art` sets the
// cover size (0 = none).
Tile {
    id: root
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0] || null
    property int art: 118
    title: "Playing"
    note: player ? (player.identity || "Player") : "Nothing playing"

    // MPRIS position is not pushed: ask for it once a second while the tile is up and playing
    Timer { interval: 1000; repeat: true; running: !!root.player && root.player.isPlaying && root.shown; onTriggered: root.player.positionChanged() }

    RowLayout {
        Layout.fillWidth: true
        spacing: 14
        Rectangle {
            visible: root.art > 0
            Layout.preferredWidth: root.art; Layout.preferredHeight: root.art
            color: Qt.alpha(Theme.main, 0.08); border.color: Theme.main
            Image {
                id: cover
                anchors { fill: parent; margins: 1 }
                source: root.player ? NotifsJs.safeImage(root.player.trackArtUrl) : ""
                sourceSize: Qt.size(root.art * 2, root.art * 2)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            MText { anchors.centerIn: parent; visible: cover.status !== Image.Ready; text: root.player ? "NO ART" : "—"; font.family: Theme.micro; color: Theme.main }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            MText {
                Layout.fillWidth: true
                raw: root.player ? (root.player.trackTitle || "Untitled") : "Silence"
                maxLength: 120
                font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 22; font.capitalization: Font.AllUppercase
            }
            MText { Layout.fillWidth: true; raw: root.player ? [root.player.trackArtist, root.player.trackAlbum].filter(s => !!s).join(" · ") : "Start something in any player."; maxLength: 120; color: Qt.alpha(Theme.ink, 0.7) }
            Item {
                visible: !!root.player && root.player.lengthSupported && root.player.length > 0
                Layout.fillWidth: true; Layout.preferredHeight: 22; Layout.topMargin: 6
                readonly property real f: root.player && root.player.length > 0 ? Math.min(1, root.player.position / root.player.length) : 0
                Rectangle { width: parent.width; height: 4; color: Qt.alpha(Theme.main, 0.25) }
                Rectangle { width: parent.width * parent.f; height: 4; color: Theme.main }
                MText { y: 8; text: root.time(root.player ? root.player.position : 0); font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.6) }
                MText { y: 8; anchors.right: parent.right; text: root.time(root.player ? root.player.length : 0); font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.6) }
            }
            Row {
                visible: !!root.player
                spacing: 6
                Chip { label: "◄◄"; onClicked: if (root.player.canGoPrevious) root.player.previous() }
                Chip { label: root.player && root.player.isPlaying ? "❚❚ PAUSE" : "► PLAY"; selected: true; onClicked: if (root.player.canTogglePlaying) root.player.togglePlaying() }
                Chip { label: "►►"; onClicked: if (root.player.canGoNext) root.player.next() }
            }
        }
    }
    function time(s) { s = Math.max(0, Math.floor(s)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0"); }
}
