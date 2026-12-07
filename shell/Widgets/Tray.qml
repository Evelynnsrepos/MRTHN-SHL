import QtQuick
import qs.Widgets
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray

// System tray icons. Left click activates, right click (or a menu-only item) opens its menu, middle = secondary.
WidgetBase {
    id: root
    implicitWidth: g.implicitWidth; implicitHeight: g.implicitHeight
    Grid {
        id: g
        rows: root.vertical ? 0 : 1
        columns: root.vertical ? 1 : 0
        spacing: 6
        Repeater {
            model: SystemTray.items
            IconImage {
                id: trayIcon
                required property var modelData
                implicitSize: 16
                source: modelData.icon
                asynchronous: true
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        const item = trayIcon.modelData;
                        if (mouse.button === Qt.MiddleButton) item.secondaryActivate();
                        else if (mouse.button === Qt.RightButton || item.onlyMenu) {
                            if (item.hasMenu) {
                                const e = root.edge.which;
                                const p = trayIcon.mapToItem(null, e === "left" ? trayIcon.width + 6 : e === "right" ? -6 : 0, e === "top" ? trayIcon.height + 6 : e === "bottom" ? -6 : 0);
                                item.display(root.edge, p.x, p.y);
                            }
                        } else item.activate();
                    }
                    onWheel: wheel => trayIcon.modelData.scroll(wheel.angleDelta.y / 120, false)
                }
            }
        }
    }
}
