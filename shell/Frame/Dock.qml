import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Theme
import qs.Services
import qs.Components

// The dock: pinned apps (desktop-file ids from the config), then running apps that aren't pinned, then
// the launcher button. A bar under an icon = it has windows. Click: focus its window (again: the next
// one), or start it. mode "always" reserves space; "autohide" opens when the pointer touches the edge.
Scope {
    id: root
    required property var frame
    readonly property var spec: frame.profile.dock
    readonly property bool vertical: spec.edge === "left" || spec.edge === "right"
    readonly property int icon: spec.iconSize
    readonly property int pad: 10
    readonly property int thick: icon + pad * 2 + 8
    property bool revealed: false
    readonly property bool shown: spec.mode === "always" || revealed

    // all windows on this monitor's workspaces
    readonly property var wins: {
        let out = [];
        frame.workspaces.forEach(w => out = out.concat(Compositor.windowsFor(w.id)));
        return out;
    }
    function entryFor(appId) { return appId ? DesktopEntries.heuristicLookup(appId) : null; }
    readonly property var items: {
        const seen = {}, out = [];
        spec.pinned.forEach(id => {
            const e = DesktopEntries.byId(id) || entryFor(id);
            if (e && !seen[e.id]) { seen[e.id] = true; out.push({ entry: e, wins: [] }); }
        });
        if (spec.running) wins.forEach(w => {
            const e = entryFor(w.appId);
            if (e && !seen[e.id]) { seen[e.id] = true; out.push({ entry: e, wins: [] }); }
        });
        wins.forEach(w => { const e = entryFor(w.appId); const it = e ? out.find(i => i.entry.id === e.id) : null; if (it) it.wins.push(w); });
        return out;
    }
    property var cycle: ({})            // entry id -> index of the window focused last

    function activate(it) {
        if (!it.wins.length) { it.entry.execute(); return; }
        const i = ((cycle[it.entry.id] ?? -1) + 1) % it.wins.length;
        cycle[it.entry.id] = i;
        Compositor.focusWindow(it.wins[i].id);
    }

    PanelWindow {
        id: win
        screen: root.frame.screen
        visible: root.spec.mode !== "off"
        anchors { top: root.spec.edge === "top"; bottom: root.spec.edge === "bottom"; left: root.spec.edge === "left"; right: root.spec.edge === "right" }
        margins { top: 10; bottom: 10; left: 10; right: 10 }
        implicitWidth: root.vertical ? (root.shown ? root.thick : 2) : list.implicitWidth + root.pad * 2
        implicitHeight: root.vertical ? list.implicitHeight + root.pad * 2 : (root.shown ? root.thick : 2)
        exclusionMode: root.spec.mode === "always" ? ExclusionMode.Auto : ExclusionMode.Normal
        exclusiveZone: root.spec.mode === "always" ? root.thick : 0
        color: "transparent"
        WlrLayershell.namespace: "mrthn-dock"
        WlrLayershell.layer: root.spec.mode === "always" ? WlrLayer.Top : WlrLayer.Overlay

        HoverHandler {
            enabled: root.spec.mode === "autohide"
            onHoveredChanged: if (hovered) { hide.stop(); root.revealed = true; } else hide.restart()
        }
        Timer { id: hide; interval: Config.timings.autohide; onTriggered: root.revealed = false }

        Rectangle {
            anchors.fill: parent
            visible: root.shown
            color: Qt.alpha(Theme.bg, 0.93)
            border.color: Qt.alpha(Theme.main, 0.5)
        }
        Grid {
            id: list
            visible: root.shown
            anchors.centerIn: parent
            rows: root.vertical ? 0 : 1
            columns: root.vertical ? 1 : 0
            spacing: 12
            Repeater {
                model: root.items
                Item {
                    id: cell
                    required property var modelData
                    readonly property bool focused: modelData.wins.some(w => w.isFocused)
                    width: root.icon + 4; height: root.icon + 4
                    Rectangle {
                        anchors.fill: parent
                        color: Qt.alpha(Theme.ink, 0.06)
                        border.color: cell.focused ? Theme.main : Qt.alpha(Theme.ink, 0.2)
                    }
                    IconImage {
                        anchors.centerIn: parent
                        implicitSize: root.icon - 8
                        source: Quickshell.iconPath(cell.modelData.entry.icon, "application-x-executable")
                        asynchronous: true
                    }
                    // running marker, on the side facing the screen
                    Rectangle {
                        visible: cell.modelData.wins.length > 0
                        readonly property bool v: root.vertical
                        width: v ? 3 : (cell.modelData.wins.length > 1 ? 22 : 12); height: v ? (cell.modelData.wins.length > 1 ? 22 : 12) : 3
                        x: v ? (root.spec.edge === "left" ? parent.width + 3 : -6) : (parent.width - width) / 2
                        y: v ? (parent.height - height) / 2 : (root.spec.edge === "top" ? parent.height + 3 : -6)
                        color: Theme.main
                    }
                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activate(cell.modelData)
                    }
                    Rectangle {
                        visible: ma.containsMouse
                        color: Theme.main
                        width: tip.implicitWidth + 10; height: 18
                        x: root.vertical ? (root.spec.edge === "left" ? parent.width + 10 : -width - 10) : (parent.width - width) / 2
                        y: root.vertical ? (parent.height - height) / 2 : (root.spec.edge === "top" ? parent.height + 8 : -height - 8)
                        z: 5
                        MText { id: tip; anchors.centerIn: parent; raw: cell.modelData.entry.name.toUpperCase(); maxLength: 40; font.family: Theme.micro; font.pixelSize: 10; color: Theme.bg }
                    }
                }
            }
            Rectangle { visible: root.spec.launcher && root.items.length > 0; width: root.vertical ? root.icon : 1; height: root.vertical ? 1 : root.icon; color: Qt.alpha(Theme.main, 0.4) }
            Rectangle {
                visible: root.spec.launcher
                width: root.icon + 4; height: root.icon + 4
                color: "transparent"; border.color: Theme.main
                MText { anchors.centerIn: parent; text: "//"; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: root.icon * 0.4; color: Theme.main }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.frame.panels && root.frame.panels.launcher) root.frame.panels.launcher.toggle() }
            }
        }
    }
}
