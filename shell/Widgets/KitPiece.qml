import QtQuick
import Quickshell
import qs.Widgets
import qs.Widgets.Kit
import qs.Theme
import qs.Services

// One of the big widgets on a bar or the dock, shrunk to its thickness. Click opens it full size
// beside the bar. Option size: how much of the thickness it takes (0.3-1).
WidgetBase {
    id: root
    readonly property real k: Math.max(0.3, Math.min(1, opt("size", 0.86)))
    readonly property real fit: !mini.item ? 0 : vertical ? thick * k / mini.item.implicitWidth : thick * k / mini.item.implicitHeight
    readonly property bool open: OnePopup.has(root)
    implicitWidth: mini.item ? Math.ceil(mini.item.implicitWidth * fit) : 0
    implicitHeight: mini.item ? Math.ceil(mini.item.implicitHeight * fit) : 0
    KitHost {
        id: mini
        spec: root.host ? root.host.spec : "rank"
        frame: root.frame; desktop: true; cardWidth: 380
        transformOrigin: Item.TopLeft; scale: root.fit; zoom: Math.max(0.5, root.fit * 1.5)
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: OnePopup.toggle(root, root.host.inside) }
    PopupWindow {
        visible: root.open
        onVisibleChanged: if (!visible) OnePopup.drop(root)
        readonly property string side: root.edge ? root.edge.which || root.edge.edge || "top" : "top"
        readonly property int away: ({ top: Edges.Bottom, bottom: Edges.Top, left: Edges.Right, right: Edges.Left })[side]
        anchor.item: root
        anchor.edges: away; anchor.gravity: away
        grabFocus: true
        color: "transparent"
        implicitWidth: big.item ? big.item.implicitWidth + 32 : 1
        implicitHeight: big.item ? big.item.implicitHeight + 32 : 1
        Rectangle {
            anchors.fill: parent; color: Qt.alpha(Theme.bg, 0.96); border.color: Qt.alpha(Theme.main, 0.5)
            KitHost { id: big; active: root.open; x: 16; y: 16; spec: root.host ? root.host.spec : "rank"; frame: root.frame; desktop: true; cardWidth: 380 }
        }
    }
}
