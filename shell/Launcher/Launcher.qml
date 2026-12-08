import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects
import "../Services/launcher.js" as LauncherJs

// Launcher as a full-screen takeover: the screen floods with color, the desktop shrinks into a
// live card in the corner, apps orbit a core, and results stand as archive cards under a
// terminal-style prompt. Type to search, "=" for the calculator. Enter runs, arrows move, Esc closes.
PanelWindow {
    id: root
    property bool open: false
    property string query: ""
    property int current: 0

    readonly property string mode: LauncherJs.mode(query, Config.fileConfig.launcher)
    readonly property bool calcMode: mode === "calc"
    readonly property string calcResult: calcMode ? (LauncherJs.calc(query.trim().slice(1)) || "") : ""
    readonly property var apps: DesktopEntries.applications.values.filter(a => !a.noDisplay)
    readonly property string term: mode === "apps" ? query : query.trim().slice(1)
    readonly property var results: calcMode ? [] : mode === "emoji" ? LauncherJs.emoji(term, 6)
        : mode === "windows" ? LauncherJs.windows(Compositor.allWindows, term, 6) : LauncherJs.filter(apps, query, 6)
    readonly property var selected: results[current] || null

    screen: Quickshell.screens.find(s => s.name === Compositor.focusedOutput) || Quickshell.screens[0]
    visible: open || flood.level > 0
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "mrthn-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function toggle() { open = !open; }
    function close() { open = false; }

    function run() {
        if (calcMode) {
            // argv list, no shell: the result can't be interpreted as a command.
            if (calcResult) Quickshell.execDetached(["wl-copy", "--", calcResult]);
        } else {
            const app = selected;
            if (!app) { cut.cut(2); return; }
            if (app.kind === "emoji") Quickshell.execDetached(["wl-copy", "--", app.char]);
            else if (app.kind === "window") Compositor.focusWindow(app.id);
            else if (app.runInTerminal && app.command.length) {
                // Terminal apps: the configured terminal, else the first one found. Values arrive as
                // positional args; the script is fixed. foot takes the command directly, the rest use -e.
                Quickshell.execDetached(["sh", "-c",
                    'for t in "$1" kitty foot alacritty ghostty konsole xterm; do [ -n "$t" ] && command -v -- "$t" >/dev/null || continue; shift; case "$t" in foot|*/foot) exec "$t" -- "$@";; *) exec "$t" -e "$@";; esac; done; exit 127',
                    "sh", Config.terminal].concat(app.command));
            } else app.execute();
        }
        cut.cut(2);
        close();
    }

    onOpenChanged: {
        if (open) {
            query = ""; current = 0; input.text = "";
            flood.flood(300);
            content.show(360);
            word.play(); status.play();
            input.forceActiveFocus();
        } else {
            content.hide(160);
            flood.drain(240);
        }
    }
    onQueryChanged: current = 0

    readonly property color ink: Theme.palette.paper
    readonly property color hot: Theme.palette.yellow

    Flood { id: flood; anchors.fill: parent; color: Theme.palette.blue; dir: "up" }

    // what you type fills the flood as a tilted wall of repeats; the row for the picked result lights up
    WordWall {
        anchors.fill: parent
        visible: flood.level > 0.6
        opacity: content.progress * 0.45
        word: (root.query.trim() || (root.calcMode ? "COMPUTE" : "RUNNER")).toUpperCase().slice(0, 24)
        rows: 6
        lit: 1 + root.current % 5
        size: Math.min(150, root.height * 0.13)
        color: Qt.darker(Theme.palette.blue, 1.6)
        litColor: Theme.palette.cyan
    }
    MarkGrid { anchors.fill: parent; visible: flood.level > 0.6; color: root.ink; opacity: 0.16 }

    Wipe {
        id: content
        anchors.fill: parent
        dir: "right"
        progress: 0
        barColor: root.hot

        // huge sideways word on the left edge
        Item {
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
            width: word.implicitHeight * 0.8
            clip: true
            ScrambleText {
                id: word
                anchors.centerIn: parent
                rotation: -90
                target: root.calcMode ? "COMPUTE" : "INITIATE"
                font.family: Theme.headline; font.weight: Font.Black
                font.pixelSize: Math.min(220, root.height * 0.2)
                font.variableAxes: ({ "wdth": 125 })
                color: Theme.main
            }
        }

        // orbit: the core and the results on rings around it
        Item {
            id: orbit
            readonly property real r: Math.min(root.height * 0.2, 220)
            x: root.width * 0.28; y: root.height * 0.1
            width: r * 2; height: r * 2

            Repeater {
                model: 3
                Rectangle {
                    required property int index
                    readonly property real rr: orbit.r * (1 - index * 0.3)
                    x: orbit.r - rr; y: orbit.r - rr
                    width: rr * 2; height: rr * 2; radius: rr
                    color: "transparent"
                    border.color: Qt.alpha(root.ink, 0.45)
                }
            }
            Rectangle {
                readonly property real rr: orbit.r * 0.2
                x: orbit.r - rr; y: orbit.r - rr; width: rr * 2; height: rr * 2; radius: rr
                color: Theme.main
            }
            Item {
                id: spin
                anchors.fill: parent
                RotationAnimation on rotation { running: root.open && Theme.motionOn; from: 0; to: 360; duration: 60000; loops: Animation.Infinite }
                Repeater {
                    model: root.results
                    Rectangle {
                        required property int index
                        readonly property real a: -Math.PI / 2 + index * (2 * Math.PI / Math.max(1, root.results.length))
                        readonly property bool on: index === root.current
                        width: on ? 18 : 10; height: width; radius: width / 2
                        x: orbit.r + Math.cos(a) * orbit.r - width / 2
                        y: orbit.r + Math.sin(a) * orbit.r - height / 2
                        color: on ? root.hot : root.ink
                        Behavior on width { NumberAnimation { duration: Theme.dur(140) } }
                    }
                }
            }
        }

        ColumnLayout {
            anchors { left: orbit.right; leftMargin: 40; verticalCenter: orbit.verticalCenter }
            spacing: 0
            Headline { text: "System"; font.pixelSize: 24; color: root.ink }
            ScrambleText {
                id: status
                target: root.calcMode ? "ARITHMETIC" : root.mode === "emoji" ? "GLYPHS" : root.mode === "windows" ? "WINDOWS (" + Compositor.allWindows.length + ")" : "APPS (" + root.apps.length + ")"
                font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 52
                font.variableAxes: ({ "wdth": 125 })
                color: root.hot
            }
            MText {
                text: root.selected ? "LOCK // A-" + String(root.current + 1).padStart(3, "0") : "NO TARGET"
                font.family: Theme.micro; color: root.ink
            }
        }

        // the desktop as a live card
        Rectangle {
            id: deskCard
            anchors { right: parent.right; rightMargin: root.width * 0.06; top: parent.top; topMargin: root.height * 0.08 }
            width: root.width * 0.25; height: width * root.height / Math.max(1, root.width)
            color: Theme.bg
            border.color: root.ink
            // Created only while open. MRTHN_NO_SCREENCOPY=1 turns it off: compositors without
            // linux-dmabuf v4 (e.g. a nested niri on a software renderer) drop the client otherwise.
            Loader {
                id: desk
                anchors { fill: parent; margins: 1 }
                active: root.open && Quickshell.env("MRTHN_NO_SCREENCOPY") !== "1"
                sourceComponent: ScreencopyView { captureSource: root.screen; live: false }
            }
            MText {
                anchors.centerIn: parent
                visible: !desk.active
                text: "SIGNAL HELD"
                font.family: Theme.micro; color: root.ink
            }
            MText {
                anchors { right: parent.right; top: parent.bottom; topMargin: 6 }
                raw: "DESK // " + (root.screen ? root.screen.name : "") + " // HELD"
                font.family: Theme.micro; color: root.ink
            }
        }

        // prompt
        Item {
            id: prompt
            anchors { left: parent.left; right: parent.right; leftMargin: root.width * 0.16; rightMargin: root.width * 0.16 }
            y: root.height * 0.55
            height: 60
            MText { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "RUNNER://"; font.family: Theme.micro; color: root.hot }
            TextInput {
                id: input
                anchors { left: parent.left; leftMargin: 110; right: hints.left; rightMargin: 20; verticalCenter: parent.verticalCenter }
                color: root.ink
                selectionColor: root.hot
                selectedTextColor: Theme.palette.blue
                font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 40
                font.capitalization: Font.AllUppercase
                maximumLength: 200
                clip: true
                cursorDelegate: Rectangle {
                    width: 22; color: root.ink
                    visible: input.cursorVisible
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite; running: root.open && Theme.motionOn; alwaysRunToEnd: true   // stops visible when motion turns off
                        NumberAnimation { to: 0; duration: 0 } PauseAnimation { duration: 500 }
                        NumberAnimation { to: 1; duration: 0 } PauseAnimation { duration: 500 }
                    }
                }
                onTextChanged: root.query = text
                Keys.onEscapePressed: root.close()
                Keys.onReturnPressed: root.run()
                Keys.onEnterPressed: root.run()
                Keys.onDownPressed: root.current = Math.min(root.current + 1, root.results.length - 1)
                Keys.onUpPressed: root.current = Math.max(root.current - 1, 0)
                Keys.onTabPressed: root.current = (root.current + 1) % Math.max(1, root.results.length)
            }
            MText { id: hints; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: "= CALC   : EMOJI   > WINDOWS   ↑↓ SELECT   ⏎ DEPLOY"; font.family: Theme.micro; color: root.ink }
            Draw { id: promptLine; anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 3; color: root.ink; from: "left" }
            Connections { target: root; function onOpenChanged() { if (root.open) promptLine.play(420); } }
        }

        // calculator result
        RowLayout {
            visible: root.calcMode
            anchors { left: prompt.left; right: prompt.right; top: prompt.bottom; topMargin: 30 }
            MText { text: "RESULT"; font.family: Theme.micro; color: root.hot }
            Headline { text: root.calcResult || "—"; font.pixelSize: 64; color: root.calcResult ? root.ink : Qt.alpha(root.ink, 0.4) }
            Item { Layout.fillWidth: true }
            MText { visible: !!root.calcResult; text: "ENTER // COPY"; font.family: Theme.micro; color: root.ink }
        }

        // archive cards: the selected one stands open, the rest show their spines
        Column {
            visible: !root.calcMode
            anchors { left: prompt.left; right: prompt.right; top: prompt.bottom; topMargin: 30 }
            spacing: 0
            Repeater {
                model: root.results
                Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool active: index === root.current
                    width: parent.width
                    height: active ? 92 : 40
                    color: active ? root.ink : "transparent"
                    Behavior on height { NumberAnimation { duration: Theme.dur(140); easing.type: Easing.OutCubic } }
                    Rectangle { visible: !row.active; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: Qt.alpha(root.ink, 0.4) }

                    MText {
                        x: 16; y: row.active ? 12 : 13
                        text: "A-" + String(row.index + 1).padStart(3, "0") + (row.active && row.modelData.genericName ? " // " : "")
                        font.family: Theme.micro
                        color: row.active ? Theme.palette.blue : root.ink
                        MText {
                            anchors.left: parent.right
                            visible: row.active
                            raw: row.modelData.genericName || ""
                            maxLength: 60
                            font.family: Theme.micro; font.capitalization: Font.AllUppercase
                            color: Theme.palette.blue
                        }
                    }
                    IconImage {
                        visible: row.active && source != ""
                        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                        implicitSize: 48
                        source: Quickshell.iconPath(row.modelData.icon, true)
                    }
                    ScrambleText {
                        id: name
                        x: row.active ? 16 : 90
                        y: row.active ? 30 : 6
                        target: row.modelData.name
                        maxLength: 80
                        font.family: Theme.headline; font.weight: Font.Black
                        font.pixelSize: row.active ? 46 : 22
                        font.capitalization: Font.AllUppercase
                        font.variableAxes: ({ "wdth": 125 })
                        color: row.active ? Theme.palette.blue : root.ink
                        Connections { target: root; function onCurrentChanged() { if (row.active) name.play(); } }
                    }
                    MText {
                        visible: row.active
                        anchors { right: parent.right; rightMargin: 80; top: parent.top; topMargin: 12 }
                        text: root.mode === "emoji" ? "ENTER // COPY" : root.mode === "windows" ? "ENTER // FOCUS" : "ENTER // DEPLOY"
                        font.family: Theme.micro
                        color: Theme.palette.blue
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onPositionChanged: root.current = row.index   // not onEntered: cards moving under a still pointer must not steal the selection
                        onClicked: { root.current = row.index; root.run(); }
                    }
                }
            }
            MText {
                visible: root.results.length === 0
                text: "NO MATCH // = ARITHMETIC  : EMOJI  > WINDOWS"
                font.family: Theme.micro
                color: root.ink
            }
        }

        MText {
            anchors { bottom: parent.bottom; bottomMargin: 14; horizontalCenter: parent.horizontalCenter }
            raw: root.calcMode ? "—Arithmetic module online.—" : root.mode === "emoji" ? "—Glyph archive online. Enter copies.—" : root.mode === "windows" ? "—Tracking " + Compositor.allWindows.length + " windows.—" : "—" + root.apps.length + " applications indexed. Ready.—"
            font.pixelSize: 12
            color: root.ink
        }
    }

    Cut { id: cut }
    // one or two frames of a pattern flash as it opens, the video's hard-cut punctuation
    Interstitial { id: openFlash; Connections { target: root; function onOpenChanged() { if (root.open) openFlash.flash(); } } }
}
