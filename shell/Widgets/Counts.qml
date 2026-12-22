import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services
import qs.Components

// Workspace and window counts: "SEC 04 // WIN 007".
WidgetBase {
    implicitWidth: t.implicitWidth; implicitHeight: t.implicitHeight
    Turned {
        id: t; on: vertical; cw: topDown
        MText {
            text: "SEC " + String(frame ? frame.workspaces.length : 0).padStart(2, "0") + " // WIN " + String(Compositor.windowCount).padStart(3, "0")
            font.family: Theme.micro; font.pixelSize: 11
            color: Qt.alpha(Theme.ink, 0.55)
        }
    }
}
