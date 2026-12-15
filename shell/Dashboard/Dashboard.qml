import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Networking
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects
import qs.Widgets.Kit

// Dashboard (Mod+S) on the focused monitor, in the style picked in settings (dashboard.style):
//   board   a full-screen grid of tiles: time and calendar, media, sound, Wi-Fi, Bluetooth, system,
//           messages, the ridge visualizer, and the quick switches along the bottom
//   column  a column on the right with the desktop left in view: clock, switches, media, then tabs
//           for messages, calendar, system, network and sound
// Esc, the SYS chip or a click outside the tiles closes it.
PanelWindow {
    id: root
    property bool open: false
    readonly property bool board: (Config.fileConfig.dashboard ? Config.fileConfig.dashboard.style : "board") !== "column"
    property int tab: 0
    readonly property var tabs: ["Messages", "Calendar", "System", "Network", "Sound"]

    // Wi-Fi key prompt for a new secured network. The key is held only here, never drawn, and cleared
    // as soon as it is handed to NetworkManager (or the prompt closes).
    property var keyTarget: null
    property string key: ""
    property string keyError: ""
    function askKey(n) { keyTarget = n; key = ""; keyError = ""; if (!board) tab = 3; }
    function closeKey() { keyTarget = null; key = ""; keyError = ""; }
    function submitKey() {
        if (!keyTarget) return;
        if (key.length < 8 || key.length > 63) { key = ""; keyError = "The key must be 8 to 63 characters."; return; }
        keyTarget.connectWithPsk(key);
        closeKey();
    }
    function pickNetwork(n) {
        if (n.connected) n.disconnect();
        else if (n.known || n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe) n.connect();
        else askKey(n);
    }

    screen: Quickshell.screens.find(s => s.name === Compositor.focusedOutput) || Quickshell.screens[0]
    property real life: open ? 1 : 0
    Behavior on life { NumberAnimation { duration: Theme.dur(root.open ? Theme.tBase : Theme.tFast) } }
    visible: open || life > 0
    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.namespace: "mrthn-dashboard"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    function toggle() { open = !open; }
    onOpenChanged: {
        closeKey();
        if (open) { Calendar.refreshIfStale(); Notifs.markRead(); keys.forceActiveFocus(); openFlash.flash(); }
    }

    // the board dims the desktop; the column leaves it as it is
    Rectangle {
        id: shade
        anchors.fill: parent
        color: Theme.bg
        opacity: root.board ? root.life * 0.72 : 0
    }
    MouseArea { anchors.fill: parent; enabled: root.open; onClicked: root.open = false }

    SystemClock { id: clock; precision: SystemClock.Seconds; enabled: root.visible }

    FocusScope {
        id: keys
        anchors { fill: parent; margins: 16 }
        focus: root.open
        Keys.onEscapePressed: if (root.keyTarget) root.closeKey(); else root.open = false
        Keys.onPressed: event => {
            if (root.keyTarget) {
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.submitKey();
                else if (event.key === Qt.Key_Backspace) root.key = root.key.slice(0, -1);
                else if (event.text && event.text.charCodeAt(0) >= 32 && root.key.length < 63) root.key += event.text;
                else return;
            } else if (!root.board && (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)) {
                root.tab = (root.tab + (event.key === Qt.Key_Tab ? 1 : root.tabs.length - 1)) % root.tabs.length;
            } else return;
            event.accepted = true;
        }
        Loader {
            anchors.fill: parent
            active: root.visible
            sourceComponent: root.board ? boardView : columnView
        }
    }

    Component {
        id: boardView
        GridLayout {
            columns: 4; columnSpacing: 12; rowSpacing: 12
            TimeTile { Layout.rowSpan: 2; Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; now: clock.date; shown: root.open; order: 0 }
            MediaTile { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; shown: root.open; order: 1 }
            WifiTile { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; dash: root; rows: 4; shown: root.open; order: 2 }
            SystemTile { Layout.rowSpan: 2; Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; shown: root.open; order: 3 }
            SoundTile { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; shown: root.open; order: 2 }
            BluetoothTile { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; shown: root.open; order: 3 }
            MessagesTile { Layout.columnSpan: 2; Layout.fillWidth: true; Layout.preferredHeight: 270; Layout.preferredWidth: 2; now: clock.date; rows: 3; shown: root.open; order: 4 }
            Tile {
                id: vox
                Layout.columnSpan: 2; Layout.fillWidth: true; Layout.preferredHeight: 270; Layout.preferredWidth: 2
                title: "Visualizer"; note: "Ridge"; shown: root.open; order: 5
                KitHost {
                    Layout.alignment: Qt.AlignHCenter
                    spec: ({ id: "spectrum", style: "ridge" })
                    desktop: true
                    cardWidth: Math.min(vox.width - 32, (270 - 80) / 0.4)
                }
            }
            Switches { Layout.columnSpan: 4; Layout.fillWidth: true; columns: 8; onDone: root.open = false }
        }
    }

    Component {
        id: columnView
        Item {
            ColumnLayout {
                anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                width: Math.min(620, parent.width)
                spacing: 10
                transform: Translate { x: root.open ? 0 : 80; Behavior on x { NumberAnimation { duration: Theme.dur(Theme.tSlow); easing.type: Easing.OutCubic } } }
                Tile {
                    Layout.fillWidth: true; shown: root.open; order: 0
                    RowLayout {
                        spacing: 18
                        Roll { value: Qt.formatTime(clock.date, "HH:mm"); family: Theme.headline; weight: Font.Black; pixelSize: 76; duration: 700 }
                        ColumnLayout {
                            spacing: 2
                            Headline { text: Qt.formatDate(clock.date, "ddd d MMM"); font.pixelSize: 20; color: Theme.main }
                            MText { raw: Weather.enabled && Weather.now ? Weather.now.temp + Weather.unit + " " + Weather.now.word : ""; maxLength: 40; font.family: Theme.micro; font.pixelSize: 11; color: Qt.alpha(Theme.ink, 0.7) }
                        }
                    }
                }
                Switches { Layout.fillWidth: true; columns: 4; onDone: root.open = false }
                MediaTile { Layout.fillWidth: true; art: 72; shown: root.open; order: 1 }
                RowLayout {
                    Layout.fillWidth: true; spacing: 6
                    Repeater {
                        model: root.tabs
                        Chip {
                            required property string modelData
                            required property int index
                            Layout.fillWidth: true
                            label: modelData.toUpperCase() + (index === 0 && Notifs.history.length ? " " + Notifs.history.length : "")
                            selected: root.tab === index
                            onClicked: root.tab = index
                        }
                    }
                }
                StackLayout {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    currentIndex: root.tab
                    MessagesTile { now: clock.date; rows: 6; shown: root.open && root.tab === 0 }
                    TimeTile { now: clock.date; clockSize: 0; events: 5; shown: root.open && root.tab === 1 }
                    SystemTile { columns: 4; shown: root.open && root.tab === 2 }
                    ColumnLayout {
                        spacing: 10
                        WifiTile { Layout.fillWidth: true; dash: root; shown: root.open && root.tab === 3 }
                        BluetoothTile { Layout.fillWidth: true; Layout.fillHeight: true; shown: root.open && root.tab === 3; order: 1 }
                    }
                    SoundTile { shown: root.open && root.tab === 4 }
                }
            }
        }
    }

    // one or two frames of a pattern flash as it opens, the video's hard-cut punctuation
    Interstitial { id: openFlash }
}
