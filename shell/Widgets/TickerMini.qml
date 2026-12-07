import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services
import qs.Effects

// A small running strip of recent notifications. Option width (px, default 260). Horizontal edges only.
WidgetBase {
    show: !vertical
    implicitWidth: opt("width", 260); implicitHeight: thick * 0.6
    clip: true
    Marquee {
        anchors.fill: parent
        text: Notifs.history.slice(0, 5).map(e => e.app + ": " + e.summary).join(" · ").toUpperCase().slice(0, 300) || "NO TRAFFIC"
        size: Math.max(10, thick * 0.32); speed: 50; color: Theme.ink
    }
}
