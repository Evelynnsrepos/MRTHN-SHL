import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell
import "../../Services/sys.js" as SysJs

// The focused app's name as a title card between corner marks, with what is known about it.
KitBase {
    id: root
    readonly property var win: Compositor.allWindows.find(w => w.isFocused) || null
    readonly property var entry: win ? DesktopEntries.heuristicLookup(win.appId || "") : null
    readonly property var ws: win ? Compositor.niriState.workspaces.find(w => w.id === win.workspaceId) : null
    art: Qt.size(560, 196)
    Watch { target: Procs }
    Repeater {
        model: [[0, 30], [0, 138], [551, 30], [551, 138]]
        Item { required property var modelData; x: modelData[0]; y: modelData[1]; Rectangle { width: 9; height: 9; color: root.tone } Rectangle { x: 4; y: parent.modelData[1] > 90 ? 14 : -24; width: 1; height: 18; color: root.tone } }
    }
    Micro { x: 20; y: 12; raw: root.ws ? (root.ws.name || "Workspace") + " " + String(root.ws.idx).padStart(2, "0") : "Desktop"; maxLength: 24; font.pixelSize: 24; color: root.tone }
    Micro { x: 300; y: 12; lineHeight: 1.1; text: root.ws ? root.ws.output + "\n" + Compositor.windowsFor(root.ws.id).length + " WINDOWS" : ""; font.pixelSize: 12; color: root.tone }
    Word { x: 16; y: 44; width: 530; height: 92; verticalAlignment: Text.AlignVCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 22; raw: root.entry ? root.entry.name : root.win ? root.win.appId || "Window" : "Nothing open"; maxLength: 30; font.pixelSize: 96; font.letterSpacing: -3; color: root.tone }
    Micro { x: 20; y: 148; width: 520; raw: "// " + (root.win ? root.win.title : ""); maxLength: 90; font.pixelSize: 13; color: root.tone }
    Micro { x: 20; y: 168; text: root.win ? "// " + SysJs.gb(Procs.of(root.win.pid).kb) + "   // CPU " + Procs.of(root.win.pid).cpu + "%   // PID " + root.win.pid : ""; font.pixelSize: 13; color: root.tone }
}
