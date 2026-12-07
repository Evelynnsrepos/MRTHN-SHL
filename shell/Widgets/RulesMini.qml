import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services
import qs.Components

// Workspaces as tiny rule banks: the index and one short line per window. Click to go there.
WidgetBase {
    id: root
    implicitWidth: g.implicitWidth; implicitHeight: g.implicitHeight
    Grid {
        id: g
        rows: root.vertical ? 0 : 1
        columns: root.vertical ? 1 : 0
        spacing: 10
        Repeater {
            model: root.frame ? root.frame.workspaces : []
            Row {
                required property var modelData
                spacing: 4
                MText { text: String(modelData.idx).padStart(2, "0"); font.family: Theme.micro; font.pixelSize: 10; color: modelData.isActive ? Theme.main : Qt.alpha(Theme.ink, 0.6) }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Repeater {
                        model: Math.min(4, Compositor.windowsFor(modelData.id).length)
                        Rectangle { required property int index; width: 22 - index * 4; height: 2; color: Theme.main }
                    }
                }
                TapHandler { onTapped: Compositor.focusWorkspace(parent.modelData) }
            }
        }
    }
}
