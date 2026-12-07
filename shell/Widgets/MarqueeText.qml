import QtQuick
import qs.Widgets
import qs.Theme
import qs.Effects

// A running band of text. Options: text, width (px, default 300). Horizontal edges only.
WidgetBase {
    show: !vertical
    implicitWidth: opt("width", 300); implicitHeight: thick * 0.7
    Marquee { anchors.fill: parent; text: String(opt("text", "MRTHN.SHL // ONLINE")); size: thick * 0.5; speed: 60; color: Theme.main }
}
