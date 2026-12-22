import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell
import Quickshell.Widgets
import "../../Services/palette.js" as PaletteJs
import "../../Services/sys.js" as SysJs

// The three windows using the most memory as squad members: load on the thin upper bar, their share
// of memory on the white one. Click one to go to it.
KitBase {
    id: root
    readonly property var list: Compositor.allWindows.map(w => ({ w: w, use: Procs.of(w.pid) })).sort((a, b) => b.use.kb - a.use.kb || a.w.id - b.w.id).slice(0, 3)
    art: Qt.size(320, 210); lean: opt("lean", 20); clickable: true
    Watch { target: Procs }
    Watch { target: Sys }
    Repeater {
        model: root.list.length
        Item {
            id: one
            required property int index
            readonly property var e: root.list[index] || { w: { appId: "", id: 0 }, use: { kb: 0, cpu: 0 } }
            readonly property var entry: DesktopEntries.heuristicLookup(e.w.appId || "")
            readonly property color hue: PaletteJs.appTone(e.w.appId, Theme.main)
            y: index * 70; width: 320; height: 64
            Rectangle {
                width: 52; height: 52; radius: 26; border.color: one.e.w.isFocused ? root.tone : Theme.ink; border.width: 2
                gradient: Gradient { GradientStop { position: 0; color: one.hue } GradientStop { position: 1; color: Theme.bg } }
                IconImage { anchors.centerIn: parent; implicitSize: 28; source: one.entry ? Quickshell.iconPath(one.entry.icon, true) : "" }
            }
            Seg { x: 64; width: 240; height: 7; parts: 5; value: one.e.use.cpu / 100; color: Theme.accent }
            Rectangle { x: 64; y: 11; width: 240; height: 7; color: Qt.alpha(Theme.ink, 0.13); Rectangle { height: 7; width: Sys.memory.total ? 240 * Math.min(1, one.e.use.kb / Sys.memory.total) : 0; color: Theme.ink } }
            Tag { x: 64; y: 25; text: "ABC"[one.index] + (one.index + 1); color: one.hue }
            Micro { x: 100; y: 26; width: 204; raw: one.entry ? one.entry.name : one.e.w.appId || "?"; maxLength: 30; font.pixelSize: 15 }
            Micro { x: 64; y: 46; text: SysJs.gb(one.e.use.kb) + " · CPU " + one.e.use.cpu + "%"; font.pixelSize: 11; color: Qt.alpha(Theme.ink, 0.6) }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Compositor.focusWindow(one.e.w.id) }
        }
    }
    Micro { visible: !root.list.length; text: "NOBODY HERE"; font.pixelSize: 15 }
}
