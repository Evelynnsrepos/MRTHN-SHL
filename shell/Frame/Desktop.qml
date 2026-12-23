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
// A second one of these, with `above` set, holds the widgets whose layer is "windows": it floats over
// the windows (under a fullscreen one). Later entries lie on top of earlier ones.
// Edit mode (ipc `desktop edit`): outlines appear and widgets can be dragged; dropping one saves its
// place for this monitor in config.json.
PanelWindow {
    id: root
    required property var frame
    property bool above: false
    readonly property var list: frame.profile.desktop
    function mine(w) { return (typeof w === "object" && w.layer === "windows") === above; }
    readonly property bool editing: !!frame.panels && frame.panels.desktopEdit
    screen: frame.screen
    visible: list.some(mine)
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "mrthn-desktop"
    WlrLayershell.layer: above ? WlrLayer.Top : WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    // widgets with something to click take the pointer, all of them while editing; the rest stays clickable.
    // Over the windows none of them does: it would swallow clicks meant for the app below.
    mask: Region { item: editing && !above ? fullArea : null; regions: root.hits }
    property list<Region> hits
    function findHits() {
        const out = [];
        for (let i = 0; i < slots.count; i++) { const s = slots.itemAt(i); if (s && s.own && (editing || !above && ( LayoutJs.widgetId(s.modelData) === "spectrum" || (s.kit && s.kit.clickable)))) out.push(s.hit); }
        hits = out;
    }
    onEditingChanged: findHits()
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
            readonly property bool own: root.mine(modelData)
            readonly property alias kit: host.item
            visible: own
            readonly property var o: typeof modelData === "string" ? ({}) : modelData
            property real live: 0                      // the size while the corner is being dragged
            readonly property real fit: o.fit ? Math.min(root.width / 1920, root.height / 1080) : 1     // preset desktops
            readonly property real scale0: live || LayoutJs.clamp(o.size, 0.3, 4, 1) * fit
            x: LayoutJs.clamp(o.x, 0, 1, 0.05 + 0.3 * (index % 3)) * root.width
            y: LayoutJs.clamp(o.y, 0, 1, 0.1 + 0.3 * (Math.floor(index / 3) % 3)) * root.height
            width: host.item ? host.item.implicitWidth * scale0 : 0
            height: host.item ? host.item.implicitHeight * scale0 : 0
            KitHost {
                id: host
                active: slot.own
                onLoaded: Qt.callLater(root.findHits)
                spec: slot.modelData
                frame: root.frame
                desktop: true
                cardWidth: LayoutJs.clamp(slot.o.width, 200, 2000, 460)
                // a tilt turns it around its middle, the size grows it from its top left corner
                transform: Scale { xScale: slot.scale0; yScale: slot.scale0 }
                zoom: slot.scale0
                transformOrigin: Item.Center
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
                        else if (slot.live) { root.save(slot.index, slot.x, slot.y, slot.live / slot.fit); slot.live = 0; }
                    }
                    onTranslationChanged: if (active) slot.live = Math.max(0.3, Math.min(4, from + translation.x / baseW))
                }
                HoverHandler { cursorShape: Qt.SizeFDiagCursor }
            }
        }
    }
}
