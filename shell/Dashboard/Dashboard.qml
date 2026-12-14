import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Networking
import Quickshell.Bluetooth
import qs.Theme
import qs.Services
import "../Services/calendar.js" as CalJs
import qs.Components
import qs.Effects
import "../Services/notifs.js" as NotifsJs

// Dashboard: a panel that drops out of the frame's top band on the focused monitor.
// Four data columns: time + calendar, media, audio devices, links (network, Bluetooth, power).
// Esc, the SYS chip or a click outside closes it.
PanelWindow {
    id: root
    property bool open: false
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0] || null
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired) || null
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var btDevices: adapter ? adapter.devices.values.filter(d => d.paired || d.connected) : []
    // linked first, then known, then strongest
    readonly property var wifiList: root.wifi ? root.wifi.networks.values.slice()
        .sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength)).slice(0, 5) : []

    // Wi-Fi key prompt for a new secured network. The key is held only here, never drawn, and cleared
    // as soon as it is handed to NetworkManager (or the prompt closes).
    property var keyTarget: null
    property string key: ""
    property string keyError: ""
    function askKey(n) { keyTarget = n; key = ""; keyError = ""; }
    function closeKey() { keyTarget = null; key = ""; keyError = ""; }
    function submitKey() {
        if (!keyTarget) return;
        if (key.length < 8 || key.length > 63) { key = ""; keyError = "KEY MUST BE 8-63 CHARACTERS"; cut.cut(2); return; }
        keyTarget.connectWithPsk(key);
        key = "";
        keyError = "";
        keyTarget = null;
    }
    function pickNetwork(n) {
        if (n.connected) n.disconnect();
        else if (n.known || n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe) n.connect();
        else askKey(n);
    }

    screen: Quickshell.screens.find(s => s.name === Compositor.focusedOutput) || Quickshell.screens[0]
    visible: open || panel.progress > 0
    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.namespace: "mrthn-dashboard"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    function toggle() { open = !open; }
    onOpenChanged: {
        closeKey();
        if (open) {
            Calendar.refreshIfStale();
            collapse.reset();
            panel.show(Theme.tSlow); head.play(); keys.forceActiveFocus();
            for (let i = 0; i < blocks.count; i++) blocks.itemAt(i).play();
        } else collapse.run();
    }

    PwObjectTracker { objects: root.sinks }

    MouseArea { anchors.fill: parent; enabled: root.open; onClicked: root.open = false }

    Telemetry { anchors.fill: parent; open: root.open; fieldTop: panel.height; panelLeft: panel.x }

    Wipe {
        id: panel
        anchors { top: parent.top; right: parent.right; rightMargin: 0 }
        width: Math.min(root.width - 40, 1240)
        height: Config.calendar ? 560 : 380        // room for the next four events
        dir: "down"
        progress: 0

        Rectangle {
            id: keys
            anchors.fill: parent
            color: Theme.bg
            focus: root.open
            Keys.onEscapePressed: if (root.keyTarget) root.closeKey(); else root.open = false
            Keys.onPressed: event => {
                if (!root.keyTarget) return;
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.submitKey();
                else if (event.key === Qt.Key_Backspace) root.key = root.key.slice(0, -1);
                else if (event.text && event.text.charCodeAt(0) >= 32 && root.key.length < 63) root.key += event.text;
                else return;
                event.accepted = true;
            }
            MouseArea { anchors.fill: parent }       // keep clicks inside from closing
            Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 3; color: Theme.main }
            Rectangle { anchors { left: parent.left; top: parent.top; bottom: parent.bottom } width: 1; color: Qt.alpha(Theme.main, 0.5) }

            ScrambleText {
                id: head
                x: 20; y: 12
                target: "SYSTEM // CONTROL"
                font.family: Theme.micro; color: Theme.main
            }

            RowLayout {
                anchors { fill: parent; topMargin: 38; leftMargin: 20; rightMargin: 20; bottomMargin: 20 }
                spacing: 24

                // ── time + calendar ──
                ColumnLayout {
                    id: timeCol
                    Layout.preferredWidth: 250
                    Layout.fillHeight: true
                    spacing: 2
                    Roll { value: Qt.formatTime(clock.date, "HH:mm"); family: Theme.headline; weight: Font.Black; pixelSize: 64; duration: 700 }
                    MText { text: "YR " + Qt.formatDate(clock.date, "yyyy // MM.dd // dddd").toUpperCase(); font.family: Theme.micro; color: Theme.main }
                    // ── up next: countdown to the next timed event; the bar fills over its last hour ──
                    Item {
                        id: upNext
                        readonly property var n: Config.calendar ? CalJs.next(Calendar.events, clock.date.getTime()) : null
                        visible: !!n
                        Layout.preferredWidth: 250; Layout.preferredHeight: 46; Layout.topMargin: 6
                        Rectangle { width: 3; height: parent.height; color: upNext.n ? (upNext.n.event.color || Theme.accent) : Theme.accent }
                        MText {
                            x: 10; y: 2
                            text: upNext.n ? upNext.n.label : ""
                            font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 18
                            color: upNext.n && upNext.n.soon >= 1 ? Theme.alarm : Theme.main
                        }
                        MText {
                            x: 10; y: 24; width: parent.width - 10
                            raw: upNext.n ? upNext.n.event.summary || "UNTITLED" : ""; maxLength: 120
                            elide: Text.ElideRight; color: Theme.ink
                        }
                        Rectangle { x: 10; y: parent.height - 2; width: parent.width - 10; height: 2; color: Qt.alpha(Theme.main, 0.2) }
                        Rectangle { x: 10; y: parent.height - 2; width: (parent.width - 10) * (upNext.n ? upNext.n.soon : 0); height: 2; color: Theme.main }
                    }
                    Item { Layout.preferredHeight: 8 }
                    Grid {
                        id: cal
                        columns: 7
                        spacing: 2
                        readonly property date first: new Date(clock.date.getFullYear(), clock.date.getMonth(), 1)
                        readonly property int offset: (first.getDay() + 6) % 7          // weeks start on Monday
                        readonly property int days: new Date(clock.date.getFullYear(), clock.date.getMonth() + 1, 0).getDate()
                        readonly property var busy: CalJs.busyDays(Calendar.events, clock.date.getFullYear(), clock.date.getMonth())
                        Repeater {
                            model: ["M", "T", "W", "T", "F", "S", "S"]
                            MText { required property string modelData; width: 32; text: modelData; font.family: Theme.micro; horizontalAlignment: Text.AlignHCenter; color: Qt.alpha(Theme.ink, 0.5) }
                        }
                        Repeater {
                            model: 42
                            Rectangle {
                                required property int index
                                readonly property int day: index - cal.offset + 1
                                readonly property bool inMonth: day >= 1 && day <= cal.days
                                readonly property bool today: day === clock.date.getDate()
                                readonly property bool busy: inMonth && !!cal.busy[day]
                                width: 32; height: 22
                                visible: index < Math.ceil((cal.offset + cal.days) / 7) * 7
                                color: today ? Theme.main : "transparent"
                                border.color: inMonth ? Qt.alpha(Theme.main, 0.25) : "transparent"
                                MText {
                                    anchors.centerIn: parent
                                    text: parent.inMonth ? String(parent.day).padStart(2, "0") : ""
                                    font.family: Theme.micro
                                    color: parent.today ? Theme.bg : Theme.ink
                                }
                                // a day with events: a notch in the corner
                                Rectangle { visible: parent.busy; anchors { right: parent.right; bottom: parent.bottom; margins: 2 } width: 5; height: 5; color: parent.today ? Theme.bg : Theme.accent }
                            }
                        }
                    }
                    // ── weather (open-meteo, opt-in) ──
                    Item { Layout.preferredHeight: 6; visible: Weather.enabled }
                    MText {
                        visible: Weather.enabled
                        raw: "ATMOS // " + (Weather.error || (Weather.now ? Weather.placeName.toUpperCase() : "SCANNING"))
                        maxLength: 60
                        font.family: Theme.micro; color: Weather.error ? Theme.alarm : Theme.main
                    }
                    RowLayout {
                        visible: Weather.enabled && !!Weather.now
                        spacing: 10
                        Headline { text: Weather.now ? Weather.now.temp + Weather.unit : ""; font.pixelSize: 34; color: Theme.ink }
                        ColumnLayout {
                            spacing: 0
                            MText { text: Weather.now ? Weather.now.word : ""; font.family: Theme.micro; color: Theme.main }
                            MText { text: Weather.now ? "FEELS " + Weather.now.feels + "° // WIND " + Weather.now.wind + (Weather.cfg.units === "imperial" ? "MPH" : "KM/H") + " // RH " + Weather.now.humidity + "%" : ""; font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.6) }
                        }
                    }
                    RowLayout {
                        visible: Weather.enabled && !!Weather.now
                        spacing: 4
                        Repeater {
                            model: Weather.now ? Weather.now.days.slice(1, 4) : []
                            Rectangle {
                                required property var modelData
                                implicitWidth: 76; implicitHeight: 40
                                color: "transparent"; border.color: Qt.alpha(Theme.main, 0.4)
                                MText { x: 6; y: 4; text: ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"][new Date(parent.modelData.date + "T12:00").getDay()] + " " + parent.modelData.max + "/" + parent.modelData.min; font.family: Theme.micro; font.pixelSize: 10; color: Theme.main }
                                MText { x: 6; y: 20; width: parent.width - 12; text: parent.modelData.word; font.family: Theme.micro; font.pixelSize: 9; color: Qt.alpha(Theme.ink, 0.7) }
                            }
                        }
                    }
                    // ── next events ──
                    Item { Layout.preferredHeight: 6 }
                    MText {
                        text: "NEXT // " + (!Config.calendar ? "NOT LINKED" : Calendar.error ? "NO SIGNAL" : Calendar.updated === 0 ? "SCANNING" : Calendar.events.length ? "CALENDAR" : "CLEAR")
                        font.family: Theme.micro; color: Config.calendar && Calendar.error ? Theme.alarm : Theme.main
                    }
                    // how to get events in: off in settings, or no Google account in GNOME Online Accounts yet
                    MText {
                        visible: !Config.calendar || Calendar.error !== ""
                        Layout.preferredWidth: 240
                        raw: !Config.calendar ? "TURN ON SETTINGS › LOOK › CALENDAR EVENTS. GOOGLE SIGNS IN THROUGH GNOME ONLINE ACCOUNTS."
                            : Calendar.error.toUpperCase() + (/evolution|not found|not running/i.test(Calendar.error) ? ". ADD GOOGLE IN GNOME ONLINE ACCOUNTS." : "")
                        maxLength: 200
                        wrapMode: Text.Wrap; font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.6)
                    }
                    Repeater {
                        model: Config.calendar ? CalJs.upcoming(Calendar.events, clock.date.getTime(), 4) : []
                        RowLayout {
                            required property var modelData
                            Layout.preferredWidth: 240
                            spacing: 6
                            Rectangle { Layout.preferredWidth: 3; Layout.fillHeight: true; color: modelData.color || Theme.accent }
                            ColumnLayout {
                                spacing: 0
                                Layout.fillWidth: true
                                MText { text: CalJs.when(modelData, clock.date.getTime()); font.family: Theme.micro; color: Theme.main }
                                MText { Layout.fillWidth: true; raw: modelData.summary; maxLength: 120; color: Theme.ink }
                            }
                        }
                    }
                }

                // ── media ──
                ColumnLayout {
                    id: mediaCol
                    Layout.preferredWidth: 300; Layout.maximumWidth: 300
                    Layout.fillHeight: true
                    spacing: 6
                    MText { text: "MEDIA // " + (root.player ? (root.player.identity || "PLAYER").toUpperCase() : "NO SIGNAL"); raw: text; maxLength: 40; font.family: Theme.micro; color: Theme.main }
                    Rectangle {
                        Layout.preferredWidth: 140; Layout.preferredHeight: 140
                        color: Qt.alpha(Theme.main, 0.08)
                        border.color: Qt.alpha(Theme.main, 0.4)
                        // album art, pixelated: decoded tiny, drawn big without smoothing. Local files only.
                        // empty slot: a crossed frame and a label, like a missing film plate
                        Item {
                            anchors.fill: parent
                            visible: art.status !== Image.Ready
                            Rectangle { anchors.centerIn: parent; width: parent.width * 1.35; height: 1; rotation: 45; color: Qt.alpha(Theme.main, 0.25) }
                            Rectangle { anchors.centerIn: parent; width: parent.width * 1.35; height: 1; rotation: -45; color: Qt.alpha(Theme.main, 0.25) }
                            Rectangle {
                                anchors.centerIn: parent
                                width: noArt.implicitWidth + 12; height: noArt.implicitHeight + 6
                                color: Theme.bg
                                MText { id: noArt; anchors.centerIn: parent; text: root.player ? "NO ART" : "NO CARRIER"; font.family: Theme.micro; color: Theme.main }
                            }
                        }
                        Image {
                            id: art
                            anchors { fill: parent; margins: 1 }
                            source: root.player ? NotifsJs.safeImage(root.player.trackArtUrl) : ""
                            sourceSize: Qt.size(28, 28)
                            smooth: false
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                    }
                    MText {
                        Layout.fillWidth: true
                        raw: root.player ? (root.player.trackTitle || "UNTITLED") : "—"
                        maxLength: 120
                        font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 20
                        font.capitalization: Font.AllUppercase
                    }
                    MText {
                        Layout.fillWidth: true
                        raw: root.player ? (root.player.trackArtist || "") : ""
                        maxLength: 120
                        color: Qt.alpha(Theme.ink, 0.7)
                    }
                    Row {
                        spacing: 6
                        visible: !!root.player
                        Chip { label: "PREV"; onClicked: if (root.player && root.player.canGoPrevious) root.player.previous() }
                        Chip { label: root.player && root.player.isPlaying ? "PAUSE" : "PLAY"; selected: !!root.player && root.player.isPlaying; onClicked: if (root.player && root.player.canTogglePlaying) root.player.togglePlaying() }
                        Chip { label: "NEXT"; onClicked: if (root.player && root.player.canGoNext) root.player.next() }
                    }
                }

                // ── audio ──
                ColumnLayout {
                    id: audioCol
                    Layout.preferredWidth: 280; Layout.maximumWidth: 300
                    Layout.fillHeight: true
                    spacing: 6
                    MText { text: "AUDIO // OUTPUT"; font.family: Theme.micro; color: Theme.main }
                    Row {
                        spacing: 2
                        Repeater {
                            model: 24
                            Rectangle {
                                required property int index
                                width: 9; height: 18
                                color: index < Math.round(Audio.volume * 24) ? (Audio.muted ? Theme.alarm : Theme.main) : Qt.alpha(Theme.ink, 0.15)
                            }
                        }
                        WheelHandler { onWheel: e => Audio.step(e.angleDelta.y > 0 ? 0.05 : -0.05) }
                    }
                    Row {
                        spacing: 6
                        Chip { label: "-5"; onClicked: Audio.step(-0.05) }
                        Chip { label: "+5"; onClicked: Audio.step(0.05) }
                        Chip { label: Audio.muted ? "UNMUTE" : "MUTE"; tone: Audio.muted ? Theme.alarm : Theme.main; onClicked: Audio.toggleMute() }
                        Chip { label: Audio.micMuted ? "MIC OFF" : "MIC ON"; tone: Audio.micMuted ? Theme.alarm : Theme.main; onClicked: Audio.toggleMic() }
                    }
                    Item { Layout.preferredHeight: 4 }
                    Repeater {
                        model: root.sinks
                        Rectangle {
                            required property var modelData
                            readonly property bool current: Audio.sink === modelData
                            Layout.fillWidth: true
                            implicitHeight: 26
                            color: current ? Theme.main : "transparent"
                            border.color: Qt.alpha(Theme.main, 0.5)
                            MText {
                                anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                verticalAlignment: Text.AlignVCenter
                                raw: (parent.modelData.nickname || parent.modelData.description || parent.modelData.name || "").toUpperCase()
                                maxLength: 60
                                font.family: Theme.micro
                                color: parent.current ? Theme.bg : Theme.ink
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Pipewire.preferredDefaultAudioSink = parent.modelData }
                        }
                    }
                    MText { visible: root.sinks.length === 0; text: "NO OUTPUT DEVICES"; font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.5) }
                }

                // ── links: network, Bluetooth, power ──
                ColumnLayout {
                    id: linkCol
                    Layout.fillWidth: true; Layout.minimumWidth: 340
                    Layout.fillHeight: true
                    spacing: 6
                    MText { text: "LINK // NETWORK"; font.family: Theme.micro; color: Theme.main }
                    MText {
                        raw: root.wired && root.wired.connected ? "WIRED // " + (root.wired.name || "") + " // CONNECTED" : (root.wired ? "WIRED // OFFLINE" : "")
                        visible: !!root.wired
                        font.family: Theme.micro
                    }
                    Row {
                        spacing: 6
                        visible: !!root.wifi
                        Chip { label: Networking.wifiEnabled ? "WIFI ON" : "WIFI OFF"; selected: Networking.wifiEnabled; onClicked: Networking.wifiEnabled = !Networking.wifiEnabled }
                    }
                    // key prompt replaces the list while it is open
                    Rectangle {
                        visible: !!root.keyTarget
                        Layout.fillWidth: true
                        implicitHeight: keyCol.implicitHeight + 16
                        color: Qt.alpha(Theme.main, 0.08)
                        border.color: Theme.main
                        Column {
                            id: keyCol
                            x: 8; y: 8
                            width: parent.width - 16
                            spacing: 4
                            MText { width: parent.width; raw: root.keyTarget ? "KEY FOR // " + root.keyTarget.name : ""; maxLength: 60; font.family: Theme.micro; color: Theme.main }
                            MText { visible: !root.key; text: "TYPE THE NETWORK KEY"; color: Qt.alpha(Theme.ink, 0.5); font.family: Theme.micro }
                            // typed key as solid squares, never as text
                            Row {
                                visible: !!root.key
                                height: 14; spacing: 3
                                Repeater { model: Math.min(root.key.length, 24); Rectangle { width: 9; height: 9; y: 2; color: Theme.ink } }
                            }
                            MText { visible: !!root.keyError; width: parent.width; wrapMode: Text.Wrap; raw: root.keyError; maxLength: 120; font.family: Theme.micro; color: Theme.alarm }
                            MText { width: parent.width; wrapMode: Text.Wrap; text: "ENTER // LINK   ESC // ABORT"; font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.5) }
                        }
                    }
                    Repeater {
                        model: root.keyTarget ? [] : root.wifiList
                        Rectangle {
                            id: net
                            required property var modelData
                            readonly property bool secured: modelData.security !== WifiSecurityType.Open && modelData.security !== WifiSecurityType.Owe
                            Layout.fillWidth: true
                            implicitHeight: 24
                            color: modelData.connected ? Theme.main : "transparent"
                            border.color: Qt.alpha(Theme.main, 0.4)
                            MText {
                                anchors { left: parent.left; leftMargin: 8; right: bars.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                raw: (net.secured && !net.modelData.known ? "▣ " : "") + net.modelData.name
                                    + (net.modelData.connected ? " // LINKED" : net.modelData.stateChanging ? " // LINKING" : "")
                                maxLength: 48
                                font.family: Theme.micro
                                color: net.modelData.connected ? Theme.bg : Theme.ink
                            }
                            // signal as four stepped bars
                            Row {
                                id: bars
                                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                spacing: 2
                                Repeater {
                                    model: 4
                                    Rectangle {
                                        required property int index
                                        width: 3; height: 4 + index * 3
                                        anchors.bottom: parent.bottom
                                        color: net.modelData.signalStrength > index * 0.25 ? (net.modelData.connected ? Theme.bg : Theme.main) : Qt.alpha(Theme.ink, 0.2)
                                    }
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.pickNetwork(net.modelData)
                            }
                            Connections {
                                target: net.modelData
                                function onConnectionFailed(reason) {
                                    if (!net.modelData.known) root.askKey(net.modelData);   // wrong key: ask again
                                    root.keyError = "LINK FAILED // " + ConnectionFailReason.toString(reason).toUpperCase();
                                }
                            }
                        }
                    }
                    Item { Layout.preferredHeight: 6 }
                    MText { text: "LINK // BLUETOOTH"; font.family: Theme.micro; color: Theme.main }
                    Row {
                        spacing: 6
                        visible: !!root.adapter
                        Chip { label: root.adapter && root.adapter.enabled ? "BT ON" : "BT OFF"; selected: !!root.adapter && root.adapter.enabled; onClicked: if (root.adapter) root.adapter.enabled = !root.adapter.enabled }
                    }
                    MText { visible: !root.adapter; text: "NO ADAPTER"; font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.5) }
                    Repeater {
                        model: root.btDevices.slice(0, 4)
                        Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 24
                            color: modelData.connected ? Theme.main : "transparent"
                            border.color: Qt.alpha(Theme.main, 0.4)
                            MText {
                                anchors { fill: parent; leftMargin: 8 }
                                verticalAlignment: Text.AlignVCenter
                                raw: (parent.modelData.name || parent.modelData.address) + (parent.modelData.batteryAvailable ? " // " + Math.round(parent.modelData.battery * 100) + "%" : "")
                                maxLength: 48
                                font.family: Theme.micro
                                color: parent.modelData.connected ? Theme.bg : Theme.ink
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: parent.modelData.connected ? parent.modelData.disconnect() : parent.modelData.connect()
                            }
                        }
                    }
                    Item { Layout.fillHeight: true }
                    MText {
                        visible: UPower.displayDevice && UPower.displayDevice.isLaptopBattery
                        text: "POWER // " + Math.round((UPower.displayDevice ? UPower.displayDevice.percentage : 0) * 100) + "%" + (UPower.onBattery ? " // BATTERY" : " // MAINS")
                        font.family: Theme.micro
                        color: Theme.main
                    }
                }
            }
            // blocks build in left to right after the panel drops
            Repeater {
                id: blocks
                model: [timeCol, mediaCol, audioCol, linkCol]
                Assemble { required property var modelData; required property int index; target: modelData; delay: Theme.tBase + index * Theme.stagger }
            }
            Scanlines { anchors.fill: parent; strength: 0.08 }
        }
    }
    Collapse { id: collapse; target: panel; onFinished: if (!root.open) { panel.progress = 0; reset(); } }

    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.open }
    Cut { id: cut }
    // one or two frames of a pattern flash as it opens, the video's hard-cut punctuation
    Interstitial { id: openFlash; Connections { target: root; function onOpenChanged() { if (root.open) openFlash.flash(); } } }
}
