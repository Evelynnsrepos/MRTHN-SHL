import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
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
    // the visualizers take the pointer (their media card), all widgets while editing; the rest of the desktop stays clickable
    mask: Region { item: editing ? fullArea : null; regions: root.hits }
    property list<Region> hits
    function findHits() {
        const out = [];
        for (let i = 0; i < slots.count; i++) { const s = slots.itemAt(i); if (s && LayoutJs.widgetId(s.modelData) === "spectrum") out.push(s.hit); }
        hits = out;
    }
    Item { id: fullArea; anchors.fill: parent }

    // writes into the list this screen shows: its own if it has one, else the ALL SCREENS one, so
    // moving a widget never forks a second list that later additions in Settings don't reach
    function save(index, x, y, size) {
        const l = JSON.parse(JSON.stringify(Config.fileConfig.layout));
        const where = l.monitors[frame.output] && l.monitors[frame.output].desktop !== undefined ? frame.output : "*";
        const own = l.monitors[where] || (l.monitors[where] = {});
        const d = JSON.parse(JSON.stringify(list));
        const e = typeof d[index] === "string" ? { id: d[index] } : d[index];
        e.x = Math.round(x / width * 1000) / 1000;
        e.y = Math.round(y / height * 1000) / 1000;
        if (size !== undefined) e.size = Math.round(size * 100) / 100;
        d[index] = e;
        own.desktop = d;
        Config.save({ layout: l });
    }

    Repeater {
        id: slots
        model: root.list
        onItemAdded: Qt.callLater(root.findHits)
        onItemRemoved: Qt.callLater(root.findHits)
        Item {
            id: slot
            readonly property Region hit: Region { item: slot }
            required property var modelData
            required property int index
            readonly property var o: typeof modelData === "string" ? ({}) : modelData
            property real live: 0                      // the size while the corner is being dragged
            readonly property real scale0: live || LayoutJs.clamp(o.size, 0.3, 4, 1)
            x: LayoutJs.clamp(o.x, 0, 1, 0.05 + 0.3 * (index % 3)) * root.width
            y: LayoutJs.clamp(o.y, 0, 1, 0.1 + 0.3 * (Math.floor(index / 3) % 3)) * root.height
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
            // resize: drag the corner square; the widget scales from its top left
            Rectangle {
                visible: root.editing
                width: 18; height: 18
                x: parent.width - width / 2; y: parent.height - height / 2
                color: Theme.main
                MText { anchors.centerIn: parent; text: "⤡"; font.pixelSize: 12; color: Theme.bg }
                DragHandler {
                    id: grip
                    target: null
                    property real from: 1
                    property real baseW: 1
                    onActiveChanged: {
                        if (active) { from = slot.scale0; baseW = Math.max(1, slot.width / slot.scale0); }
                        else if (slot.live) { root.save(slot.index, slot.x, slot.y, slot.live); slot.live = 0; }
                    }
                    onTranslationChanged: if (active) slot.live = Math.max(0.3, Math.min(4, from + translation.x / baseW))
                }
                HoverHandler { cursorShape: Qt.SizeFDiagCursor }
            }
        }
    }
}
