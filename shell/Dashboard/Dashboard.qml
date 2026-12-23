import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Bluetooth
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects
import "../Services/calendar.js" as CalJs

// Dashboard (Mod+S) on the focused monitor, full screen, in the style picked in settings (dashboard.style):
//   hub         a clock core in a turning defrag ring, cables out to panels on both sides (media,
//               calendar, messages | system, Wi-Fi, Bluetooth, sound), live readings on a leader fan
//               under the core, the quick switches below
//   trajectory  a huge clock, the switches, then the day as one line across the screen (solid behind
//               you, dotted ahead, today's events as targets), media, messages and system below
//   flood       the main color floods the screen: a giant dark clock, the weekday as a tilted word
//               wall, dark cut-corner plates wired to it, the switches along the bottom
// Esc or a click outside the panels closes it.
PanelWindow {
    id: root
    property bool open: false
    readonly property string style: Config.fileConfig.dashboard ? Config.fileConfig.dashboard.style : "hub"
    readonly property bool flood: style === "flood"

    // Wi-Fi key prompt for a new secured network. The key is held only here, never drawn, and cleared
    // as soon as it is handed to NetworkManager (or the prompt closes).
    property var keyTarget: null
    property string key: ""
    property string keyError: ""
    function askKey(n) { keyTarget = n; key = ""; keyError = ""; }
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

    // Shown on the focused screen, then held there while visible (see Compositor.panelScreen).

    property var pinnedScreen: null

    onVisibleChanged: pinnedScreen = visible ? screen : null

    screen: Compositor.panelScreen(pinnedScreen)
    property real life: open ? 1 : 0
    Behavior on life { NumberAnimation { duration: Theme.dur(root.open ? Theme.tBase : Theme.tFast) } }
    visible: open || life > 0
    mask: open ? null : gone            // on its way out it must not catch clicks meant for the windows
    Region { id: gone }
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

    // the desktop goes dark behind it, or under a flood of the main color
    Rectangle {
        id: shade
        anchors.fill: parent
        color: root.flood ? Theme.main : Theme.bg
        opacity: root.life * (root.flood ? 1 : 0.86)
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
            } else return;
            event.accepted = true;
        }
        Loader {
            anchors.fill: parent
            active: root.visible
            sourceComponent: root.style === "trajectory" ? trajView : root.flood ? floodView : hubView
        }
    }

    // ── hub ──
    Component {
        id: hubView
        Item {
            id: hub
            readonly property real cw: Math.min(540, width * 0.28)        // side column width
            readonly property real gap: 18
            readonly property real cx: width / 2
            readonly property real cy: height * 0.4
            readonly property real r: Math.max(90, Math.min((width - 2 * cw - 160) / 2, height * 0.27))
            readonly property real reach: r * 0.62                          // leader fan spacing
            // a panel's middle on the side facing the core, for the cables
            function port(t, left) { return Qt.point(left ? t.x + t.width + 8 : t.x - 8, t.y + t.height / 2); }

            MediaTile { id: hMedia; look: "ticks"; x: 0; y: 0; width: hub.cw; height: hub.height * 0.27; art: Math.min(118, height - 70); shown: root.open; order: 1 }
            TimeTile { id: hCal; look: "ticks"; x: 0; y: hMedia.height + hub.gap; width: hub.cw; height: hub.height * 0.38; now: clock.date; clockSize: 0; events: 3; shown: root.open; order: 2 }
            MessagesTile { id: hMsg; look: "ticks"; x: 0; y: hCal.y + hCal.height + hub.gap; width: hub.cw; height: hub.height - y; now: clock.date; rows: 3; shown: root.open; order: 3 }
            SystemTile { id: hSys; look: "ticks"; x: hub.width - hub.cw; y: 0; width: hub.cw; height: hub.height * 0.3; columns: 4; shown: root.open; order: 1 }
            WifiTile { id: hWifi; look: "ticks"; x: hSys.x; y: hSys.height + hub.gap; width: hub.cw; height: hub.height * 0.25; dash: root; rows: 3; shown: root.open; order: 2 }
            BluetoothTile { id: hBt; look: "ticks"; x: hSys.x; y: hWifi.y + hWifi.height + hub.gap; width: hub.cw; height: hub.height * 0.18; shown: root.open; order: 3 }
            SoundTile { id: hSound; look: "ticks"; x: hSys.x; y: hBt.y + hBt.height + hub.gap; width: hub.cw; height: hub.height - y; shown: root.open; order: 4 }

            // the core: a turning defrag ring, orbit rings inside, the clock in the middle
            DefragRing { x: hub.cx - hub.r; y: hub.cy - hub.r; width: hub.r * 2; height: hub.r * 2; inner: 0.84; color: Qt.alpha(Theme.main, 0.3); lit: Theme.main }
            Orbit { id: hOrbit; x: hub.cx - hub.r * 0.78; y: hub.cy - hub.r * 0.78; width: hub.r * 1.56; height: hub.r * 1.56; rings: 3; color: Qt.alpha(Theme.main, 0.7); dot: Theme.accent }
            Column {
                anchors { horizontalCenter: parent.left; horizontalCenterOffset: hub.cx; verticalCenter: parent.top; verticalCenterOffset: hub.cy }
                spacing: 6
                Roll { anchors.horizontalCenter: parent.horizontalCenter; value: Qt.formatTime(clock.date, "HH:mm"); family: Theme.headline; weight: Font.Black; pixelSize: Math.round(hub.r * 0.42); duration: 700 }
                MText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    raw: Qt.formatDate(clock.date, "ddd · dd.MM.yyyy").toUpperCase() + " · WK " + CalJs.week(clock.date)
                    maxLength: 60; font.family: Theme.micro; font.pixelSize: 12; font.letterSpacing: 2; color: Theme.main
                }
            }
            MText {
                anchors.horizontalCenter: parent.left; anchors.horizontalCenterOffset: hub.cx
                y: hub.cy - hub.r - 28
                raw: "CORE // UP " + Sys.uptime + " H · LOAD " + Sys.load.toFixed(2); maxLength: 60
                font.family: Theme.micro; font.pixelSize: 11; font.letterSpacing: 2; color: Qt.alpha(Theme.ink, 0.5)
            }
            // cables from the ring out to every panel; dotted when the panel has nothing to show
            Repeater {
                // a plain count, so live values never rebuild (and replay) the cables
                model: 7
                Cable {
                    required property int index
                    readonly property var modelData: [[hMedia, true], [hCal, true], [hMsg, true], [hSys, false], [hWifi, false], [hBt, false], [hSound, false]][index]
                    readonly property bool busy: index === 0 ? !!hMedia.player : index === 2 ? Notifs.history.length > 0
                                               : index === 5 ? !!Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled : true
                    readonly property point to: hub.port(modelData[0], modelData[1])
                    // leave the ring on the panel's own side, above the reading fan
                    readonly property real raw: Math.atan2(to.y - hub.cy, to.x - hub.cx)
                    readonly property real a: modelData[1] ? Math.min(Math.PI * 1.3, Math.max(Math.PI * 0.84, raw < 0 ? raw + 2 * Math.PI : raw))
                                                          : Math.max(-Math.PI * 0.3, Math.min(Math.PI * 0.16, raw))
                    x1: hub.cx + Math.cos(a) * (hub.r + 6); y1: hub.cy + Math.sin(a) * (hub.r + 6)
                    x2: to.x; y2: to.y
                    color: Theme.main; split: busy ? 1 : 0
                    Component.onCompleted: play(200 + index * 60, 500)
                }
            }
            // live readings on a fan of leader lines under the core
            Repeater {
                model: 4
                Item {
                    id: rd
                    required property int index
                    readonly property var modelData: [{ l: "CPU", v: Sys.cpu, u: "%" }, { l: "MEM", v: Sys.mem, u: "%" }, { l: "GPU", v: Sys.gpu, u: "%" }, { l: "TEMP", v: Sys.temp, u: "°" }][index]
                    readonly property real tx: hub.cx + (index - 1.5) * hub.reach
                    readonly property real ty: hub.cy + hub.r + (index === 0 || index === 3 ? 40 : 80)
                    readonly property real a: Math.atan2(ty - hub.cy, tx - hub.cx)
                    Leader {
                        id: lead
                        x1: hub.cx + Math.cos(rd.a) * hub.r * 0.78; y1: hub.cy + Math.sin(rd.a) * hub.r * 0.78
                        x2: rd.tx; y2: rd.ty
                        color: Theme.accent
                        Component.onCompleted: play(500 + rd.index * 80, 420)
                    }
                    Column {
                        x: rd.tx - 10; y: rd.ty + 16
                        MText { text: rd.modelData.l; font.family: Theme.micro; font.pixelSize: 11; color: Theme.main }
                        Row {
                            MText { text: rd.modelData.v < 0 ? "—" : String(rd.modelData.v); font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 40 }
                            MText { text: rd.modelData.u; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 18; color: Theme.main }
                        }
                    }
                }
            }
            Switches {
                x: hub.cw + 60; width: hub.width - 2 * hub.cw - 120
                y: hub.height - height
                columns: width > 900 ? 8 : 4
                onDone: root.open = false
            }
        }
    }

    // ── trajectory ──
    Component {
        id: trajView
        Item {
            id: tj
            readonly property real lineY: height * 0.56
            readonly property real nowAt: (clock.date.getHours() * 60 + clock.date.getMinutes()) / 1440
            readonly property real big: Math.min(height * 0.24, width * 0.13)
            readonly property var next: Config.calendar ? CalJs.next(Calendar.events, clock.date.getTime()) : null

            MText { raw: Qt.formatDate(clock.date, "dddd").toUpperCase() + " · WEEK " + CalJs.week(clock.date); maxLength: 40; font.family: Theme.micro; font.pixelSize: 12; font.letterSpacing: 2; color: Theme.main }
            MText { anchors.right: parent.right; raw: "UP " + Sys.uptime + " H · LOAD " + Sys.load.toFixed(2); maxLength: 40; font.family: Theme.micro; font.pixelSize: 12; font.letterSpacing: 2; color: Qt.alpha(Theme.ink, 0.5) }
            Rectangle { y: 24; width: parent.width; height: 2; color: Theme.main }

            Roll { id: tjClock; y: 44; value: Qt.formatTime(clock.date, "HH:mm"); family: Theme.headline; weight: Font.Black; pixelSize: Math.round(tj.big); duration: 700 }
            MText { x: tjClock.width + 10; y: tjClock.y + tjClock.height - height - tj.big * 0.06; text: Qt.formatTime(clock.date, ":ss"); font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: Math.round(tj.big * 0.3); color: Theme.main }
            Column {
                x: tj.width * 0.64; y: 60
                spacing: 10
                MText { text: Qt.formatDate(clock.date, "dd.MM"); font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: Math.round(tj.big * 0.6); color: "transparent"; style: Text.Outline; styleColor: Theme.main }
                MText { raw: Weather.enabled && Weather.now ? Weather.now.temp + Weather.unit + " " + Weather.now.word.toUpperCase() : ""; maxLength: 40; font.family: Theme.micro; font.pixelSize: 13; font.letterSpacing: 1; color: Theme.accent }
                MText { raw: tj.next ? "NEXT · " + tj.next.event.summary.toUpperCase() + " · " + tj.next.label : ""; maxLength: 80; font.family: Theme.micro; font.pixelSize: 13; font.letterSpacing: 1; color: Theme.accent }
            }
            Switches { y: tj.lineY - height - 70; width: Math.min(tj.width, 1100); columns: 8; onDone: root.open = false }
            RuleBank { x: tj.width * 0.55; y: tj.lineY - 230; width: tj.width * 0.45; rows: 6; seed: 4; from: "right"; color: Qt.alpha(Theme.main, 0.25); Component.onCompleted: play(150, 500) }

            // the day: 00:00 at the left edge, 24:00 at the right; solid up to now, dotted after
            Rectangle { y: tj.lineY - 1.5; width: tj.width * tj.nowAt; height: 3; color: Theme.main }
            Repeater {
                model: Math.max(0, Math.floor(tj.width * (1 - tj.nowAt) / 12))
                Rectangle { required property int index; x: tj.width * tj.nowAt + 8 + index * 12; y: tj.lineY - 1.5; width: 3; height: 3; color: Theme.main }
            }
            Repeater {
                model: 25
                Item {
                    required property int index
                    x: tj.width * index / 24; y: tj.lineY
                    Rectangle { x: -1; y: -height / 2; width: 2; height: parent.index % 6 ? 12 : 26; color: parent.index / 24 <= tj.nowAt ? Theme.main : Qt.alpha(Theme.main, 0.5) }
                    MText { visible: parent.index % 6 === 0; x: parent.index === 24 ? -width : parent.index ? -width / 2 : 0; y: 18; text: String(parent.index).padStart(2, "0") + ":00"; font.family: Theme.micro; font.pixelSize: 11; color: Theme.main }
                }
            }
            Rectangle { x: tj.width * tj.nowAt - 1; y: tj.lineY - 40; width: 2; height: 80; color: Theme.accent }
            Rectangle { x: tj.width * tj.nowAt - 9; y: tj.lineY - 9; width: 18; height: 18; radius: 9; color: Theme.accent }
            MText { x: tj.width * tj.nowAt + 10; y: tj.lineY - 58; text: "NOW " + Qt.formatTime(clock.date, "HH:mm"); font.family: Theme.micro; font.pixelSize: 12; font.letterSpacing: 1; color: Theme.accent }
            // today's events as targets on the line, labels on leaders above and below in turn
            Repeater {
                model: Config.calendar ? CalJs.dayLine(Calendar.events, clock.date.getTime()) : []
                Item {
                    id: ev
                    required property var modelData
                    required property int index
                    readonly property real ex: tj.width * modelData.at
                    readonly property bool up: index % 2 === 1
                    readonly property color tone: modelData.done ? Qt.alpha(Theme.main, 0.7) : Theme.accent
                    Leader { x1: ev.ex; y1: tj.lineY; x2: ev.ex + 50; y2: tj.lineY + (ev.up ? -90 : 90); color: ev.tone; mark: false }
                    Item {
                        x: ev.ex - 12; y: tj.lineY - 12; width: 24; height: 24
                        Rectangle { anchors.fill: parent; radius: 12; color: Theme.bg; border.color: ev.tone; border.width: 2 }
                        Rectangle { anchors.centerIn: parent; width: 32; height: 2; color: ev.tone }
                        Rectangle { anchors.centerIn: parent; width: 2; height: 32; color: ev.tone }
                    }
                    Column {
                        x: ev.ex + 40; y: ev.up ? tj.lineY - 90 - height : tj.lineY + 94
                        MText { text: ev.modelData.time + (ev.modelData.done ? " · DONE" : ""); font.family: Theme.micro; font.pixelSize: 11; font.letterSpacing: 1; color: ev.tone }
                        MText { raw: ev.modelData.summary; maxLength: 40; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 20; font.capitalization: Font.AllUppercase }
                    }
                }
            }

            readonly property real lowY: height * 0.7
            readonly property real lowW: (width - 2 * 24) / 3
            MediaTile { look: "ticks"; y: tj.lowY; width: tj.lowW; height: tj.height - y; art: Math.min(110, height - 70); shown: root.open; order: 1 }
            MessagesTile { look: "ticks"; x: tj.lowW + 24; y: tj.lowY; width: tj.lowW; height: tj.height - y; now: clock.date; rows: 2; shown: root.open; order: 2 }
            SystemTile { look: "ticks"; x: 2 * (tj.lowW + 24); y: tj.lowY; width: tj.lowW; height: tj.height - y; columns: 4; shown: root.open; order: 3 }
        }
    }

    // ── flood ──
    Component {
        id: floodView
        Item {
            id: fl
            readonly property real big: Math.min(height * 0.3, width * 0.17)
            readonly property real railY: height * 0.4
            readonly property real plateW: (width - 2 * 30) / 3
            WordWall {
                anchors { fill: parent; margins: -16 }
                clip: true
                word: Qt.formatDate(clock.date, "dddd").toUpperCase()
                rows: 8; lit: 3; size: fl.height * 0.14
                color: Qt.alpha(Theme.bg, 0.16); litColor: Qt.alpha(Theme.bg, 0.3)
            }
            Roll { id: flClock; y: -fl.big * 0.12; value: Qt.formatTime(clock.date, "HH:mm"); family: Theme.headline; weight: Font.Black; pixelSize: Math.round(fl.big); color: Theme.bg; duration: 700 }
            MText {
                y: flClock.y + flClock.height + 4
                raw: Qt.formatDate(clock.date, "dd.MM.yyyy · 'WEEK' ").toUpperCase() + CalJs.week(clock.date) + (Weather.enabled && Weather.now ? " · " + Weather.now.temp + Weather.unit + " " + Weather.now.word.toUpperCase() : "")
                maxLength: 80; font.family: Theme.micro; font.pixelSize: 14; font.letterSpacing: 2; color: Theme.bg
            }
            MediaTile { id: flMedia; look: "plate"; x: fl.width * 0.62; width: fl.width * 0.38; height: fl.railY - 40; art: Math.min(140, height - 70); shown: root.open; order: 1 }
            Cable { x1: flClock.width + 20; y1: fl.big * 0.4; x2: flMedia.x - 8; y2: flMedia.height / 2; color: Theme.bg; split: flMedia.player ? 1 : 0; Component.onCompleted: play(200, 500) }
            // the rail: one dark line across, a drop to each plate under it
            Rectangle { y: fl.railY; width: fl.width; height: 3; color: Theme.bg }
            Repeater {
                model: 3
                Item {
                    required property int index
                    x: index * (fl.plateW + 30) + fl.plateW / 2; y: fl.railY
                    Rectangle { x: -6; y: -5; width: 12; height: 12; radius: 6; color: Theme.bg }
                    Rectangle { x: -1; width: 3; height: 34; color: Theme.bg }
                }
            }
            TimeTile { look: "plate"; y: fl.railY + 34; width: fl.plateW; height: fl.height - y - 86; now: clock.date; clockSize: 0; events: 3; shown: root.open; order: 2 }
            MessagesTile { look: "plate"; x: fl.plateW + 30; y: fl.railY + 34; width: fl.plateW; height: fl.height - y - 86; now: clock.date; rows: 4; shown: root.open; order: 3 }
            SystemTile { look: "plate"; x: 2 * (fl.plateW + 30); y: fl.railY + 34; width: fl.plateW; height: fl.height - y - 86; shown: root.open; order: 4 }
            Switches { y: fl.height - 52; width: fl.width; columns: 8; inverse: true; onDone: root.open = false }
        }
    }

    // one or two frames of a pattern flash as it opens, the video's hard-cut punctuation
    Interstitial { id: openFlash }
}
