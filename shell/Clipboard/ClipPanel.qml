import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// Clipboard history: drops out of the top band. Type to filter, ↑↓ pick, Enter copies back,
// Delete forgets one, Esc closes. Shows how to turn it on when the history is off.
PanelWindow {
    id: root
    property bool open: false
    property string query: ""
    property int current: 0
    readonly property var shown: Clipboard.entries
        .map((t, i) => ({ text: t, index: i }))
        .filter(e => !query || e.text.toLowerCase().indexOf(query.toLowerCase()) >= 0)
        .slice(0, 12)

    // Shown on the focused screen, then held there while visible (see Compositor.panelScreen).

    property var pinnedScreen: null

    onVisibleChanged: pinnedScreen = visible ? screen : null

    screen: Compositor.panelScreen(pinnedScreen)
    visible: open || panel.progress > 0
    mask: open ? null : gone            // on its way out it must not catch clicks meant for the windows
    Region { id: gone }
    anchors { top: true }
    implicitWidth: Math.min(screen ? screen.width - 120 : 900, 900)
    implicitHeight: 520
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.namespace: "mrthn-clipboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function toggle() { open = !open; }
    function pick() {
        const e = shown[current];
        if (!e) { cut.cut(2); return; }
        Clipboard.copy(e.text);
        cut.cut(2);
        open = false;
    }
    onOpenChanged: {
        if (open) { collapse.reset(); query = ""; input.text = ""; current = 0; panel.show(260); head.play(); input.forceActiveFocus(); }
        else collapse.run();
    }
    onQueryChanged: current = 0

    Wipe {
        id: panel
        anchors.fill: parent
        dir: "down"
        progress: 0

        Rectangle {
            anchors.fill: parent
            color: Theme.bg
            Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 3; color: Theme.main }

            ColumnLayout {
                anchors { fill: parent; margins: 18 }
                spacing: 8
                RowLayout {
                    Layout.fillWidth: true
                    ScrambleText {
                        id: head
                        target: "CLIPBOARD // " + String(Clipboard.entries.length).padStart(2, "0") + " HELD"
                        font.family: Theme.micro; color: Theme.main
                    }
                    Item { Layout.fillWidth: true }
                    MText { text: "MEMORY ONLY // 剪贴板"; font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.6) }
                    Chip { label: "CLEAR"; onClicked: Clipboard.clear() }
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 36
                    color: Qt.alpha(Theme.main, 0.08)
                    border.color: Theme.main
                    MText { x: 10; anchors.verticalCenter: parent.verticalCenter; text: "FILTER://"; font.family: Theme.micro; color: Theme.main }
                    TextInput {
                        id: input
                        anchors { left: parent.left; leftMargin: 100; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        color: Theme.ink
                        font.family: Theme.mono; font.pixelSize: 15
                        maximumLength: 200
                        clip: true
                        onTextChanged: root.query = text
                        Keys.onEscapePressed: root.open = false
                        Keys.onReturnPressed: root.pick()
                        Keys.onEnterPressed: root.pick()
                        Keys.onDownPressed: root.current = Math.min(root.current + 1, root.shown.length - 1)
                        Keys.onUpPressed: root.current = Math.max(root.current - 1, 0)
                        Keys.onDeletePressed: { const e = root.shown[root.current]; if (e) Clipboard.remove(e.index); }
                    }
                }
                MText {
                    visible: !Clipboard.enabled
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: "HISTORY OFF // add \"clipboard\": true to ~/.config/mrthn-shl/config.json to keep a history in memory (never on disk)."
                    font.family: Theme.micro
                    color: Theme.alarm
                }
                Repeater {
                    model: root.shown
                    Rectangle {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool active: index === root.current
                        Layout.fillWidth: true
                        implicitHeight: active ? 58 : 30
                        color: active ? Theme.main : "transparent"
                        Rectangle { visible: !row.active; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: Qt.alpha(Theme.main, 0.25) }
                        MText {
                            x: 8; y: 7
                            text: "C-" + String(row.modelData.index + 1).padStart(3, "0")
                            font.family: Theme.micro
                            color: row.active ? Theme.bg : Theme.main
                        }
                        MText {
                            x: 70; y: 6
                            width: parent.width - 80
                            raw: row.modelData.text
                            maxLength: 400
                            wrapMode: row.active ? Text.Wrap : Text.NoWrap
                            maximumLineCount: row.active ? 2 : 1
                            color: row.active ? Theme.bg : Theme.ink
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: root.current = row.index
                            onClicked: { root.current = row.index; root.pick(); }
                        }
                    }
                }
                MText {
                    visible: Clipboard.enabled && root.shown.length === 0
                    text: "NO SIGNAL // NOTHING COPIED YET"
                    font.family: Theme.micro
                    color: Qt.alpha(Theme.ink, 0.5)
                }
                Item { Layout.fillHeight: true }
            }
            Scanlines { anchors.fill: parent; strength: 0.08 }
        }
    }
    Collapse { id: collapse; target: panel; onFinished: if (!root.open) { panel.progress = 0; reset(); } }
    Cut { id: cut }
    // one or two frames of a pattern flash as it opens, the video's hard-cut punctuation
    Interstitial { id: openFlash; Connections { target: root; function onOpenChanged() { if (root.open) openFlash.flash(); } } }
}
