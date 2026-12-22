import QtQuick
import qs.Widgets
import Quickshell
import Quickshell.Widgets
import qs.Theme
import qs.Services
import qs.Components
import "../Services/sys.js" as SysJs
import "../Services/palette.js" as PaletteJs

// One button per window. Options: scope "output" (default: every workspace of this monitor) or
// "workspace" (only the active one); icons (bool, default true); width (max px per button, default 180).
// look vault (or a vault bar): inventory cells, as wide as the memory each window uses, in a color per app.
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
    readonly property bool cells: look === "vault" && !vertical
    Watch { target: Procs; on: root.cells }
    implicitWidth: cells ? vault.implicitWidth : g.implicitWidth; implicitHeight: cells ? thick - 8 : g.implicitHeight
    Row {
        id: vault
        visible: root.cells
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Repeater {
            model: ScriptModel { values: root.cells ? root.wins : []; objectProp: "id" }
            Rectangle {
                id: cell
                required property var modelData
                readonly property var entry: DesktopEntries.heuristicLookup(modelData.appId || "")
                readonly property int kb: Procs.of(modelData.pid || 0).kb
                readonly property color tone: PaletteJs.appTone(modelData.appId, Theme.main)
                // 64 px, up to 300 at 6 GB and more
                width: Math.round(64 + 236 * Math.sqrt(Math.min(1, kb / 6291456))); height: root.thick - 8
                Behavior on width { NumberAnimation { duration: Theme.dur(Theme.tSlow); easing.type: Easing.OutCubic } }
                gradient: Gradient {
                    GradientStop { position: 0.25; color: Qt.tint(Theme.bg, Qt.alpha(Theme.ink, 0.12)) }
                    GradientStop { position: 1; color: cell.tone }
                }
                border.color: Theme.ink; border.width: modelData.isFocused ? 2 : 0
                clip: true
                Rectangle {
                    width: Math.min(cell.width, nameT.implicitWidth + 8); height: 15; color: cell.tone
                    MText { id: nameT; x: 4; width: Math.min(implicitWidth, cell.width - 8); anchors.verticalCenter: parent.verticalCenter; raw: (cell.entry ? cell.entry.name : cell.modelData.appId || "?").toUpperCase(); maxLength: 30; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.bg }
                }
                MText { visible: cell.kb > 0 && cell.width > 100; x: 6; anchors { bottom: parent.bottom; bottomMargin: 3 } text: SysJs.gb(cell.kb); font.family: Theme.micro; font.pixelSize: 11 }
                IconImage {
                    anchors { right: parent.right; bottom: parent.bottom; margins: 5 }
                    implicitSize: Math.min(30, cell.height - 20)
                    source: cell.entry ? Quickshell.iconPath(cell.entry.icon, true) : ""
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Compositor.focusWindow(cell.modelData.id) }
            }
        }
    }
    Grid {
        id: g
        visible: !root.cells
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
