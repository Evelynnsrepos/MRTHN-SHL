import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Widgets.Kit
import "../Services/layout.js" as LayoutJs

// The desktop layer: big field-kit widgets on the wallpaper, under every window. Each entry in the
// layout's "desktop" list has x/y (share of the screen, 0-1, its top-left corner) and size (scale).
// Edit mode (ipc `desktop edit`): outlines appear and widgets can be dragged; dropping one saves its
// place for this monitor in config.json.
PanelWindow {
    id: root
    required property var frame
    readonly property var list: frame.profile.desktop
    readonly property bool editing: !!frame.panels && frame.panels.desktopEdit
    screen: frame.screen
    visible: list.length > 0
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "mrthn-desktop"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    // only the widgets take the pointer, and only while editing; the rest of the desktop stays clickable
    mask: Region { item: editing ? fullArea : null }
    Item { id: fullArea; anchors.fill: parent }

    function save(index, x, y) {
        const l = JSON.parse(JSON.stringify(Config.fileConfig.layout));
        const own = l.monitors[frame.output] || (l.monitors[frame.output] = {});
        const d = JSON.parse(JSON.stringify(list));
        const e = typeof d[index] === "string" ? { id: d[index] } : d[index];
        e.x = Math.round(x / width * 1000) / 1000;
        e.y = Math.round(y / height * 1000) / 1000;
        d[index] = e;
        own.desktop = d;
        Config.save({ layout: l });
    }

    Repeater {
        model: root.list
        Item {
            id: slot
            required property var modelData
            required property int index
            readonly property var o: typeof modelData === "string" ? ({}) : modelData
            readonly property real scale0: LayoutJs.clamp(o.size, 0.3, 4, 1)
            x: LayoutJs.clamp(o.x, 0, 1, 0.05 + 0.3 * (index % 3)) * root.width
            y: LayoutJs.clamp(o.y, 0, 1, 0.1 + 0.3 * Math.floor(index / 3)) * root.height
            width: host.item ? host.item.implicitWidth * scale0 : 0
            height: host.item ? host.item.implicitHeight * scale0 : 0
            KitHost {
                id: host
                spec: slot.modelData
                frame: root.frame
                desktop: true
                cardWidth: LayoutJs.clamp(slot.o.width, 200, 2000, 460)
                scale: slot.scale0
                transformOrigin: Item.TopLeft
            }
            Rectangle {
                visible: root.editing
                anchors.fill: parent
                color: Qt.alpha(Theme.main, 0.06)
                border.color: Theme.main
                border.width: 1
            }
            DragHandler {
                enabled: root.editing
                onActiveChanged: if (!active) root.save(slot.index, slot.x, slot.y)
            }
        }
    }
}
