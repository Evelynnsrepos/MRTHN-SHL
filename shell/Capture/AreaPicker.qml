import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// Screenshot: drag an area on the focused monitor (or F for the whole monitor, Esc to cancel).
// The picker hides itself, grim captures, the PNG goes to ~/Pictures/Screenshots and the clipboard.
// Every value reaches the command as a separate argument; nothing is pasted into shell code.
PanelWindow {
    id: root
    property bool open: false
    property point a: Qt.point(0, 0)
    property point b: Qt.point(0, 0)
    property bool dragging: false
    property bool capturing: false
    readonly property rect sel: Qt.rect(Math.min(a.x, b.x), Math.min(a.y, b.y), Math.abs(a.x - b.x), Math.abs(a.y - b.y))
    readonly property string dir: (Quickshell.env("XDG_PICTURES_DIR") || (Quickshell.env("HOME") + "/Pictures")) + "/Screenshots"

    // Shown on the focused screen, then held there while visible (see Compositor.panelScreen).

    property var pinnedScreen: null

    onVisibleChanged: pinnedScreen = visible ? screen : null

    screen: Compositor.panelScreen(pinnedScreen)
    visible: open && !capturing
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "mrthn-capture"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function start() { a = b = Qt.point(0, 0); dragging = false; capturing = false; open = true; }
    function capture(r) {
        if (r.width < 4 || r.height < 4) { cut.cut(2); return; }
        const s = root.screen;
        const geom = Math.round(s.x + r.x) + "," + Math.round(s.y + r.y) + " " + Math.round(r.width) + "x" + Math.round(r.height);
        const file = root.dir + "/mrthn-" + Qt.formatDateTime(new Date(), "yyyyMMdd-hhmmss") + ".png";
        proc.command = ["sh", "-c", 'mkdir -p -- "$1" && grim -g "$2" -- "$3" && wl-copy --type image/png < "$3"', "sh", root.dir, geom, file];
        proc.file = file;
        capturing = true;
        later.start();                  // let the compositor drop this overlay before grim runs
    }

    Timer { id: later; interval: 150; onTriggered: proc.running = true }
    Process {
        id: proc
        property string file: ""
        onExited: code => {
            root.capturing = false;
            root.open = false;
            Quickshell.execDetached(code === 0
                ? ["notify-send", "-a", "Capture", "Screenshot saved", file + " (also on the clipboard)"]
                : ["notify-send", "-a", "Capture", "-u", "critical", "Screenshot failed", "grim exited with code " + code]);
        }
    }

    // dim everything but the selection
    Rectangle { x: 0; y: 0; width: parent.width; height: root.sel.y; color: Qt.alpha(Theme.bg, 0.6) }
    Rectangle { x: 0; y: root.sel.y + root.sel.height; width: parent.width; height: parent.height - y; color: Qt.alpha(Theme.bg, 0.6) }
    Rectangle { x: 0; y: root.sel.y; width: root.sel.x; height: root.sel.height; color: Qt.alpha(Theme.bg, 0.6) }
    Rectangle { x: root.sel.x + root.sel.width; y: root.sel.y; width: parent.width - x; height: root.sel.height; color: Qt.alpha(Theme.bg, 0.6) }

    // selection: hairline + corner brackets + size readout
    Item {
        x: root.sel.x; y: root.sel.y; width: root.sel.width; height: root.sel.height
        visible: root.sel.width > 0
        Rectangle { anchors.fill: parent; color: "transparent"; border.color: Qt.alpha(Theme.main, 0.6) }
        Repeater {
            model: 4
            Item {
                required property int index
                width: 18; height: 18
                x: index % 2 ? parent.width - width + 3 : -3
                y: index > 1 ? parent.height - height + 3 : -3
                Rectangle { width: 18; height: 3; color: Theme.main; y: parent.index > 1 ? 15 : 0 }
                Rectangle { width: 3; height: 18; color: Theme.main; x: parent.index % 2 ? 15 : 0 }
            }
        }
        MText {
            anchors { left: parent.left; top: parent.bottom; topMargin: 8 }
            text: Math.round(root.sel.width) + " × " + Math.round(root.sel.height) + " // " + Math.round(root.sel.x) + "," + Math.round(root.sel.y)
            font.family: Theme.micro
            color: Theme.main
            style: Text.Outline; styleColor: Theme.bg
        }
    }

    // crosshair lines following the pointer before the drag starts
    Rectangle { visible: !root.dragging && mouse.containsMouse; x: mouse.mouseX; width: 1; height: parent.height; color: Qt.alpha(Theme.main, 0.5) }
    Rectangle { visible: !root.dragging && mouse.containsMouse; y: mouse.mouseY; height: 1; width: parent.width; color: Qt.alpha(Theme.main, 0.5) }

    MText {
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 40 }
        text: "CAPTURE // DRAG AN AREA   F // WHOLE MONITOR   ESC // ABORT"
        font.family: Theme.micro
        color: Theme.main
        style: Text.Outline; styleColor: Theme.bg
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.CrossCursor
        onPressed: m => { root.a = root.b = Qt.point(m.x, m.y); root.dragging = true; }
        onPositionChanged: m => { if (root.dragging) root.b = Qt.point(m.x, m.y); }
        onReleased: { root.dragging = false; root.capture(root.sel); }
    }

    Item {
        id: keysItem
        anchors.fill: parent
        focus: root.open
        Keys.onEscapePressed: root.open = false
        Keys.onPressed: e => { if (e.key === Qt.Key_F) root.capture(Qt.rect(0, 0, root.width, root.height)); }
    }
    onOpenChanged: if (open) forceFocus.start()
    Timer { id: forceFocus; interval: 1; onTriggered: keysItem.forceActiveFocus() }

    Cut { id: cut }
}
