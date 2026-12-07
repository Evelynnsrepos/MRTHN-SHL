import QtQuick
import qs.Widgets
import Quickshell
import Quickshell.Widgets
import qs.Theme
import qs.Services
import qs.Components

// One button per window. Options: scope "output" (default: every workspace of this monitor) or
// "workspace" (only the active one); icons (bool, default true); width (max px per button, default 180).
// Vertical edges show icons only. Click focuses the window. Titles are untrusted plain text.
WidgetBase {
    id: root
    readonly property string scope: opt("scope", "output")
    readonly property bool icons: opt("icons", true)
    readonly property var wins: {
        const f = root.frame;
        if (!f) return [];
        const ws = scope === "workspace" ? (f.activeWs ? [f.activeWs] : []) : f.workspaces;
        let out = [];
        ws.forEach(w => out = out.concat(Compositor.windowsFor(w.id)));
        return out;
    }
    implicitWidth: g.implicitWidth; implicitHeight: g.implicitHeight
    Grid {
        id: g
        rows: root.vertical ? 0 : 1
        columns: root.vertical ? 1 : 0
        spacing: 6
        Repeater {
            model: ScriptModel { values: root.wins; objectProp: "id" }
            Rectangle {
                id: btn
                required property var modelData
                readonly property var entry: DesktopEntries.heuristicLookup(modelData.appId || "")
                implicitWidth: root.vertical ? root.thick - 12 : Math.min(root.opt("width", 180), row.implicitWidth + 16)
                implicitHeight: root.vertical ? root.thick - 12 : 24
                color: modelData.isFocused ? Theme.main : "transparent"
                border.color: Qt.alpha(Theme.main, modelData.isFocused ? 1 : 0.45)
                clip: true
                Row {
                    id: row
                    anchors.centerIn: parent
                    spacing: 6
                    IconImage {
                        visible: root.icons && !!btn.entry
                        anchors.verticalCenter: parent.verticalCenter
                        implicitSize: root.vertical ? btn.implicitHeight - 8 : 14
                        source: btn.entry ? Quickshell.iconPath(btn.entry.icon, true) : ""
                    }
                    MText {
                        visible: !root.vertical || !btn.entry
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, root.vertical ? btn.implicitWidth - 4 : root.opt("width", 180) - 40)
                        raw: root.vertical ? (btn.modelData.appId || "?").slice(0, 2).toUpperCase() : (btn.modelData.title || btn.modelData.appId || "WINDOW")
                        maxLength: 80
                        font.family: Theme.micro; font.pixelSize: 10
                        color: btn.modelData.isFocused ? Theme.bg : Theme.ink
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Compositor.focusWindow(btn.modelData.id) }
            }
        }
    }
}
