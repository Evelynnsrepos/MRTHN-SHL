import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell
import Quickshell.Widgets
import "../../Services/kit.js" as KitJs
import "../../Services/palette.js" as PaletteJs
import "../../Services/sys.js" as SysJs

// Every open window as an item in a vault: the more memory it uses, the more cells it fills, and the
// biggest one hangs out of its frame. Click one to go to it.
KitBase {
    id: root
    readonly property var list: Compositor.allWindows.map(w => ({ w: w, kb: Procs.of(w.pid).kb })).sort((a, b) => b.kb - a.kb || a.w.id - b.w.id)
    readonly property var cells: KitJs.pack(list.map(e => e.kb), 6, 4)
    art: Qt.size(480, 392); clickable: true
    Watch { target: Procs }
    Watch { target: Sys }
    Rectangle { width: 480; height: 392; color: Qt.alpha(Theme.bg, 0.94) }
    Rectangle {
        width: 480; height: 42; color: root.dark
        Word { x: 16; anchors.verticalCenter: parent.verticalCenter; text: "Vault"; font.pixelSize: 17 }
        Micro { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: root.list.length + " OPEN · " + SysJs.gb(Sys.memory.used) + " / " + SysJs.gb(Sys.memory.total); font.pixelSize: 13 }
    }
    Repeater {      // the empty frame
        model: 24
        Rectangle { required property int index; x: 14 + index % 6 * 76; y: 56 + Math.floor(index / 6) * 82; width: 72; height: 78; color: "transparent"; border.color: Qt.alpha(Theme.ink, 0.14) }
    }
    Repeater {
        model: root.cells.length
        Rectangle {
            id: cell
            required property int index
            readonly property var c: root.cells[index] || { i: 0, x: 0, y: 0, w: 1, h: 1 }
            readonly property var e: root.list[c.i] || { w: { appId: "", id: 0 }, kb: 0 }
            readonly property var entry: DesktopEntries.heuristicLookup(e.w.appId || "")
            readonly property string label: (entry ? entry.name : e.w.appId || "?").toUpperCase()
            readonly property color hue: PaletteJs.appTone(e.w.appId, Theme.main)
            readonly property bool big: index === 0 && c.w > 1
            z: big ? 2 : 1
            x: 14 + c.x * 76; y: 56 + c.y * 82; width: c.w * 76 - 4; height: c.h * 82 - 4
            gradient: Gradient { GradientStop { position: 0.2; color: root.dark } GradientStop { position: 1; color: cell.hue } }
            border.color: Theme.ink; border.width: e.w.isFocused ? 2 : 0
            Item {      // the name as a ghost pattern
                anchors.fill: parent; clip: true
                MText { visible: cell.c.w > 1; width: parent.width; height: parent.height; raw: (cell.label + " ").repeat(40); maxLength: 400; wrapMode: Text.WrapAnywhere; font.family: Theme.micro; font.pixelSize: 15; opacity: 0.12 }
            }
            IconImage {
                anchors.centerIn: parent; anchors.horizontalCenterOffset: cell.big ? 22 : 0; anchors.verticalCenterOffset: cell.big ? 20 : 6
                implicitSize: Math.min(cell.width, cell.height) * (cell.big ? 0.95 : 0.5); rotation: cell.big ? -12 : 0
                source: cell.entry ? Quickshell.iconPath(cell.entry.icon, true) : ""
            }
            Tag { text: cell.c.w > 1 ? cell.label.slice(0, 12) + " " + SysJs.gb(cell.e.kb) : SysJs.gb(cell.e.kb); color: cell.hue }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Compositor.focusWindow(cell.e.w.id) }
        }
    }
}
