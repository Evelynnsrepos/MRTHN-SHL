import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// A side console: a full-height column that wipes in from the right edge of the focused monitor,
// a huge sideways word down its outer edge, a scrambled header and a code line. The mixer, links,
// optics and ONI panels are consoles. Esc or a click outside closes; content goes in `body`.
PanelWindow {
    id: root
    default property alias body: content.data
    property bool open: false
    property string word: "CONSOLE"            // the sideways word
    property string heading: ""                // scrambled header line
    property string code: ""                   // small right-aligned code
    property int panelWidth: 520
    property bool typing: false                // a text field inside wants the keyboard (ONI)
    signal opened()
    signal keyPressed(var event)

    function toggle() { open = !open; }
    function flashCut() { cut.cut(2); }

    // Shown on the focused screen, then held there while visible (see Compositor.panelScreen).

    property var pinnedScreen: null

    onVisibleChanged: pinnedScreen = visible ? screen : null

    screen: Compositor.panelScreen(pinnedScreen)
    visible: open || stage.progress > 0
    mask: open ? null : gone            // on its way out it must not catch clicks meant for the windows
    Region { id: gone }
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "mrthn-console"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? (typing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand) : WlrKeyboardFocus.None

    onOpenChanged: {
        if (open) { collapse.reset(); stage.show(Theme.tSlow); head.play(); rules.play(200, 600); keys.forceActiveFocus(); flash.flash(); opened(); }
        else collapse.run();
    }

    MouseArea { anchors.fill: parent; onClicked: root.open = false }

    Wipe {
        id: stage
        anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
        width: Math.min(root.panelWidth, root.width - 40)
        dir: "left"
        progress: 0
        barColor: Theme.accent

        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(Theme.bg, 0.97)
            Rectangle { anchors { left: parent.left; top: parent.top; bottom: parent.bottom } width: 3; color: Theme.main }
            MouseArea { anchors.fill: parent }       // clicks inside never close it
            MarkGrid { anchors.fill: parent; pitch: 96; color: Qt.alpha(Theme.ink, 0.08) }
            // left edge ruler: a tick every 12 px, a long one every 5th
            Column {
                anchors { left: parent.left; leftMargin: 6; top: parent.top; topMargin: 18 }
                spacing: 10
                Repeater {
                    model: Math.floor(root.height / 12)
                    Rectangle { required property int index; width: index % 5 === 0 ? 9 : 4; height: 1; color: Qt.alpha(Theme.main, index % 5 === 0 ? 0.7 : 0.35) }
                }
            }
            // footer: a ragged rule bank and the console's code
            RuleBank {
                id: rules
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 22; rightMargin: 74; bottomMargin: 30 }
                height: 46
                rows: 4; pitch: 11; lineWidth: 2
                seed: root.word.length * 7
                color: Qt.alpha(Theme.main, 0.55)
            }
            MText {
                anchors { left: rules.left; bottom: parent.bottom; bottomMargin: 10 }
                text: "MRTHN-SHL // " + root.word + " // CONSOLE " + String(root.word.length * 37 % 97).padStart(2, "0") + "-" + Qt.formatTime(clockTick.now, "HHmmss")
                font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.5)
            }
            Timer { id: clockTick; property date now: new Date(); running: root.open; repeat: true; interval: 1000; onTriggered: now = new Date() }

            // the sideways word, cut off by the panel edge like the trailer's title cards
            Item {
                anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                width: 64
                clip: true
                Headline {
                    anchors.centerIn: parent
                    rotation: 90
                    text: root.word
                    font.pixelSize: 84
                    color: Qt.alpha(Theme.main, 0.16)
                }
            }

            Item {
                id: keys
                anchors.fill: parent
                focus: root.open
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) { root.open = false; event.accepted = true; return; }
                    root.keyPressed(event);
                }
            }

            ColumnLayout {
                anchors { fill: parent; leftMargin: 22; rightMargin: 74; topMargin: 22; bottomMargin: 96 }
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    ScrambleText { id: head; target: root.heading; font.family: Theme.micro; color: Theme.main }
                    Item { Layout.fillWidth: true }
                    MText { raw: root.code; font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.55) }
                }
                Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.alpha(Theme.main, 0.5) }
                Item {
                    id: content
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }
            Scanlines { anchors.fill: parent; strength: 0.07 }
        }
    }
    Collapse { id: collapse; target: stage; onFinished: if (!root.open) { stage.progress = 0; reset(); } }
    Cut { id: cut }
    Interstitial { id: flash }
}
