import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Theme
import qs.Services
import qs.Components
import "../Services/niri.js" as NiriJs

// Alt-tab: the shell's window switcher. Alt+Tab / Alt+Shift+Tab (niri binds from the keybind editor)
// call step(1) / step(-1). Windows come most recently used first; each step focuses the picked window
// at once, so a quick tap is already a switch. The list closes when Alt is let go, on Enter, a click,
// or after a moment without steps; Esc goes back to the window you started from. Reopening within a
// couple of seconds carries on through the same list, so a slow walk down it still works.
PanelWindow {
    id: root
    property bool open: false
    property var shots: null            // the overview's window pictures (url(id)), when there is one
    property var order: []
    property int index: 0
    property var origin: null
    property real closedAt: 0
    readonly property var current: order[index] || null
    readonly property var entry: current ? DesktopEntries.heuristicLookup(current.appId || "") : null

    function step(dir) {
        if (!open && (Date.now() - closedAt > 2000 || !order.length)) {
            order = NiriJs.mru(Compositor.allWindows);
            index = 0;
            origin = order[0] || null;
        }
        if (!order.length) return;
        index = (index + dir + order.length) % order.length;
        Compositor.focusWindow(order[index].id);
        open = true;
        idle.restart();
    }
    function pick(i) { index = i; Compositor.focusWindow(order[i].id); close(); }
    function cancel() { if (origin) Compositor.focusWindow(origin.id); order = []; close(); }
    function close() { open = false; closedAt = Date.now(); }
    function wsLabel(w) {
        const ws = Compositor.niriState.workspaces.find(s => s.id === w.workspaceId);
        return ws ? (ws.name || String(ws.idx).padStart(2, "0")) : "—";
    }

    // closes a quick walk when Alt was let go before this window got the keyboard
    Timer { id: idle; interval: 1400; onTriggered: root.close() }

    // Shown on the focused screen, then held there while visible (see Compositor.panelScreen).

    property var pinnedScreen: null

    onVisibleChanged: pinnedScreen = visible ? screen : null

    screen: Compositor.panelScreen(pinnedScreen)
    property real life: open ? 1 : 0
    Behavior on life { NumberAnimation { duration: Theme.dur(root.open ? Theme.tFast : 120) } }
    visible: open || life > 0
    mask: open ? null : gone            // on its way out it must not catch clicks meant for the windows
    Region { id: gone }
    anchors { top: true; left: true; right: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "mrthn-switcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Rectangle { anchors.fill: parent; color: Theme.bg; opacity: 0.6 * root.life }
    MouseArea { anchors.fill: parent; onClicked: root.close() }

    Item {
        id: keys
        anchors.fill: parent
        focus: root.open
        Keys.onReleased: event => { if (event.key === Qt.Key_Alt || event.key === Qt.Key_Meta || event.key === Qt.Key_Super_L) root.close(); }
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) root.cancel();
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.close();
            else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Right) root.step(1);
            else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Left) root.step(-1);
            else return;
            event.accepted = true;
        }
    }

    Column {
        id: body
        anchors.centerIn: parent
        width: Math.min(parent.width - 80, 1600)
        spacing: 18
        opacity: root.life
        transform: Translate { y: (1 - root.life) * 16 }

        Item {
            width: parent.width; height: name.implicitHeight
            Headline {
                id: name
                text: root.current ? (root.entry && root.entry.name ? root.entry.name : root.current.appId || "Window") : ""
                font.pixelSize: 96
                width: Math.min(implicitWidth, parent.width * 0.6); elide: Text.ElideRight
            }
            Column {
                anchors { left: name.right; leftMargin: 24; bottom: parent.bottom; bottomMargin: 14; right: hint.left; rightMargin: 24 }
                spacing: 4
                MText { width: parent.width; raw: root.current ? root.current.title : ""; maxLength: 160; font.pixelSize: 18 }
                MText {
                    text: root.current ? "WS " + root.wsLabel(root.current) + " · " + (root.index + 1) + " / " + root.order.length + (root.current.isFloating ? " · FLOATING" : "") : ""
                    font.family: Theme.micro; font.pixelSize: 11; font.letterSpacing: 1; color: Theme.main
                }
            }
            MText {
                id: hint
                anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 14 }
                text: "ALT+TAB NEXT · SHIFT BACK · ESC CANCEL · LET GO TO STAY"
                font.family: Theme.micro; font.pixelSize: 11; color: Qt.alpha(Theme.ink, 0.7)
            }
        }
        Rectangle { width: parent.width; height: 2; color: Theme.main }

        ListView {
            id: cards
            width: parent.width; height: 320
            orientation: ListView.Horizontal
            spacing: 16
            interactive: false
            model: root.order
            currentIndex: root.index
            highlightRangeMode: ListView.ApplyRange
            preferredHighlightBegin: width * 0.25; preferredHighlightEnd: width * 0.75
            highlightMoveDuration: Theme.dur(Theme.tFast)
            delegate: Rectangle {
                id: card
                required property var modelData
                required property int index
                readonly property bool sel: index === root.index
                readonly property var entry: DesktopEntries.heuristicLookup(modelData.appId || "")
                readonly property string shot: root.shots ? (root.shots.rev, root.shots.url(modelData.id)) : ""
                width: sel ? 380 : 280
                height: sel ? 300 : 220
                anchors.bottom: parent ? parent.bottom : undefined
                color: Qt.alpha(Theme.bg, 0.95)
                border.color: sel ? Theme.main : modelData.isUrgent ? Theme.alarm : Qt.alpha(Theme.main, 0.45)
                border.width: sel ? 2 : 1
                Behavior on width { NumberAnimation { duration: Theme.dur(Theme.tFast); easing.type: Easing.OutCubic } }
                Behavior on height { NumberAnimation { duration: Theme.dur(Theme.tFast); easing.type: Easing.OutCubic } }

                Rectangle {     // the window's picture when the overview has one, else its icon on a plate
                    id: plate
                    x: 8; y: 8; width: parent.width - 16; height: parent.height - 40
                    color: Qt.alpha(Theme.ink, 0.06)
                    clip: true
                    Image { anchors.fill: parent; source: card.shot; fillMode: Image.PreserveAspectFit; asynchronous: true; visible: status === Image.Ready }
                    IconImage {
                        visible: !card.shot
                        anchors.centerIn: parent
                        implicitSize: Math.min(parent.height * 0.45, 96)
                        source: card.entry ? Quickshell.iconPath(card.entry.icon, true) : Quickshell.iconPath("application-x-executable", true)
                    }
                    Rectangle {
                        width: num.implicitWidth + 10; height: 16
                        color: card.sel ? Theme.main : Qt.alpha(Theme.main, 0.6)
                        MText { id: num; anchors.centerIn: parent; text: String(card.index + 1); font.family: Theme.micro; font.pixelSize: 10; color: Theme.bg }
                    }
                }
                MText {
                    x: 10; anchors { bottom: parent.bottom; bottomMargin: 9 }
                    width: parent.width * 0.6
                    raw: (card.entry && card.entry.name ? card.entry.name : card.modelData.appId || "window").toUpperCase(); maxLength: 40
                    font.family: Theme.micro; font.pixelSize: 11; font.bold: true
                    color: card.sel ? Theme.ink : Qt.alpha(Theme.ink, 0.8)
                }
                MText {
                    anchors { right: parent.right; rightMargin: 10; bottom: parent.bottom; bottomMargin: 9 }
                    text: (card.modelData.isUrgent ? "● " : "") + "WS " + root.wsLabel(card.modelData)
                    font.family: Theme.micro; font.pixelSize: 10
                    color: card.modelData.isUrgent ? Theme.alarm : card.sel ? Theme.main : Qt.alpha(Theme.ink, 0.55)
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.pick(card.index) }
            }
        }
    }
}
