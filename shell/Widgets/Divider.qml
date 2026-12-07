import QtQuick
import qs.Widgets
import qs.Theme

// A short hairline between groups.
WidgetBase {
    implicitWidth: vertical ? thick * 0.5 : 1
    implicitHeight: vertical ? 1 : thick * 0.5
    Rectangle { anchors.fill: parent; color: Qt.alpha(Theme.main, 0.45) }
}
