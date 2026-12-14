import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services
import qs.Effects
import qs.Components

// Unread messages; click opens the history. Dissolves in again when a new one arrives.
WidgetBase {
    id: root
    implicitWidth: chip.implicitWidth; implicitHeight: chip.implicitHeight
    PixelDissolve {
        id: tag
        width: chip.implicitWidth; height: chip.implicitHeight
        Chip {
            id: chip
            // plate and slant looks: a red stamp while anything is unread
            readonly property bool stamp: (root.look === "plate" || root.look === "slant") && Notifs.unread > 0 && !Notifs.dnd
            implicitHeight: root.look === "plate" ? root.thick : 24
            border.color: stamp ? Theme.alarm : tone
            tone: Notifs.dnd ? Qt.alpha(Theme.ink, 0.5) : stamp ? Theme.alarm : Theme.main
            selected: Notifs.unread > 0
            label: Perf.running ? "PERF TEST" : (Notifs.dnd ? "DND" : (root.vertical ? "" : "MSG ") + String(Notifs.unread).padStart(2, "0"))
            onClicked: if (root.panels && root.panels.history) root.panels.history.open = !root.panels.history.open
        }
    }
    Connections { target: Notifs; function onUnreadChanged() { if (Notifs.unread > 0) tag.replay(); } }
    Connections { target: root.frame; function onPerfTick() { tag.replay(); } }
}
