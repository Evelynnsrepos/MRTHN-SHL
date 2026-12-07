import QtQuick
import qs.Widgets.Kit
import Quickshell.Services.Mpris
import qs.Theme
import qs.Services
import qs.Effects
import qs.Components

// TICKER // MARQUEE: a lit band running a headline (option text, else the newest notification, else
// now playing), with a small strip of recent messages under it. Turns orange while a critical one is unread.
KitBase {
    id: root
    readonly property var latest: Notifs.history[0] || null
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) || null
    readonly property bool alarm: !!latest && latest.urgency === 2 && Notifs.unread > 0
    readonly property string headline: String(opt("text", "")) || (latest ? (latest.app + " // " + latest.summary) : player ? (player.trackTitle || "") : "ALL CLEAR")
    title: ""
    bodyHeight: 96
    Rectangle {
        width: parent.width; height: 62
        color: root.alarm ? "#FF4A10" : Theme.main
        Marquee { anchors.fill: parent; text: root.headline.toUpperCase().slice(0, 80); twin: "通知"; size: 40; speed: 120; color: Theme.bg }
    }
    Rectangle {
        y: 68; width: parent.width; height: 24
        color: Qt.alpha(Theme.ink, 0.06)
        clip: true
        Marquee {
            anchors.fill: parent
            text: Notifs.history.slice(0, 5).map(e => e.app + ": " + e.summary).join(" · ").toUpperCase().slice(0, 300) || "NO TRAFFIC"
            size: 11; speed: 50; color: Theme.ink
        }
    }
}
