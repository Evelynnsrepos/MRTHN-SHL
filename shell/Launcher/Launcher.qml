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

// The launcher, in the look picked in settings (launcher.style):
//   palette  a box in the upper middle of the screen, results listed under the prompt
//   drop     a sheet that drops from under the top bar, results as tiles side by side
//   column   a column down the left side, results listed under the prompt
//   flood    the original full-screen takeover: the screen floods with color, the desktop shrinks into
//            a live card, apps orbit a core, results stand as archive cards under a terminal prompt
// Type to search, "=" for the calculator, ":" emoji, ">" windows. Enter runs, arrows move, Esc or a
// click outside closes. The three compact looks leave the desktop in view.
PanelWindow {
    id: root
    property bool open: false
    property string query: ""
    property int current: 0

    readonly property string look: Config.fileConfig.launcher && Config.fileConfig.launcher.style || "palette"
    readonly property bool floods: look === "flood"
    readonly property int limit: floods ? 6 : look === "drop" ? 7 : 8
    readonly property string mode: LauncherJs.mode(query, Config.fileConfig.launcher)
    readonly property bool calcMode: mode === "calc"
    readonly property string calcResult: calcMode ? (LauncherJs.calc(query.trim().slice(1)) || "") : ""
    readonly property var apps: DesktopEntries.applications.values.filter(a => !a.noDisplay)
    readonly property string term: mode === "apps" ? query : query.trim().slice(1)
    readonly property var results: calcMode ? [] : mode === "emoji" ? LauncherJs.emoji(term, limit)
        : mode === "windows" ? LauncherJs.windows(Compositor.allWindows, term, limit) : LauncherJs.filter(apps, query, limit)
    readonly property var selected: results[current] || null

    screen: Quickshell.screens.find(s => s.name === Compositor.focusedOutput) || Quickshell.screens[0]
    visible: open || flood.level > 0 || compact.opacity > 0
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
            query = ""; current = 0; input.text = ""; compactInput.text = "";
            if (floods) {
                flood.flood(300);
                content.show(360);
                word.play(); status.play();
                input.forceActiveFocus();
            } else compactInput.forceActiveFocus();
        } else if (content.progress > 0 || flood.level > 0) {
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
                active: root.open && root.floods && Quickshell.env("MRTHN_NO_SCREENCOPY") !== "1"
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

    // ── compact looks: palette, drop, column ──
    // the shell's top edge, so the drop sheet hangs under the bar
    readonly property var topEdge: screen ? Config.profileFor(screen.name).edges.top : null
    readonly property int topClear: !topEdge || topEdge.style === "none" ? 0 : topEdge.size + (topEdge.style === "floating" || topEdge.style === "islands" ? topEdge.margin : 0)
    function nav(event) {
        if (event.key === Qt.Key_Escape) root.close();
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.run();
        else if (event.key === Qt.Key_Down || (root.look === "drop" && event.key === Qt.Key_Right && compactInput.cursorPosition === compactInput.length)) root.current = Math.min(root.current + 1, root.results.length - 1);
        else if (event.key === Qt.Key_Up || (root.look === "drop" && event.key === Qt.Key_Left && compactInput.cursorPosition === compactInput.length && root.current > 0)) root.current = Math.max(root.current - 1, 0);
        else if (event.key === Qt.Key_Tab) root.current = (root.current + 1) % Math.max(1, root.results.length);
        else return;
        event.accepted = true;
    }

    // a click outside closes; a light dim says the keyboard is taken
    Rectangle {
        anchors.fill: parent
        visible: !root.floods
        color: Qt.alpha(Theme.bg, 0.25 * compact.opacity)
        MouseArea { anchors.fill: parent; enabled: root.open && !root.floods; onClicked: root.close() }
    }

    Rectangle {
        id: compact
        readonly property bool drop: root.look === "drop"
        readonly property bool column: root.look === "column"
        opacity: root.open && !root.floods ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(root.open ? Theme.tFast : 120) } }
        // where each look sits; it slides in from its own edge
        readonly property real slide: (1 - opacity) * 24
        x: drop ? 0 : column ? -slide * 2 : Math.round((root.width - width) / 2)
        y: drop ? root.topClear - slide : column ? root.topClear : Math.round(root.height * 0.2) - slide / 2
        width: drop ? root.width : column ? Math.min(440, root.width * 0.34) : Math.min(680, root.width - 80)
        height: column ? root.height - root.topClear : compactBody.implicitHeight + 24
        color: Theme.bg
        border.color: Qt.alpha(Theme.main, 0.55)
        MouseArea { anchors.fill: parent }          // clicks inside stay inside
        // accent rule on the edge facing the desktop
        Rectangle {
            color: Theme.main
            x: compact.column ? parent.width - 3 : 0; y: compact.column ? 0 : parent.height - 3
            width: compact.column ? 3 : parent.width; height: compact.column ? parent.height : 3
        }

        ColumnLayout {
            id: compactBody
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            anchors.leftMargin: compact.drop ? Math.max(12, root.width * 0.08) : 16
            anchors.rightMargin: anchors.leftMargin
            spacing: 8

            // header: mode and count on the left, keys on the right
            RowLayout {
                Layout.fillWidth: true
                MText {
                    text: (root.calcMode ? "COMPUTE" : root.mode === "emoji" ? "GLYPHS" : root.mode === "windows" ? "WINDOWS // " + Compositor.allWindows.length : "RUN // " + root.apps.length + " APPS")
                    font.family: Theme.micro; color: Theme.main
                }
                Item { Layout.fillWidth: true }
                MText {
                    visible: !compact.column || root.width > 1400
                    text: "= CALC  : EMOJI  > WINDOWS  ⏎ RUN"
                    font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.45)
                }
            }
            // prompt
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: compact.drop ? 52 : 44
                MText { id: caret; anchors.verticalCenter: parent.verticalCenter; text: "›"; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 30; color: Theme.main }
                TextInput {
                    id: compactInput
                    anchors { left: caret.right; leftMargin: 10; right: parent.right; verticalCenter: parent.verticalCenter }
                    color: Theme.ink
                    selectionColor: Theme.main
                    selectedTextColor: Theme.bg
                    font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: compact.drop ? 34 : 28
                    font.capitalization: Font.AllUppercase
                    maximumLength: 200
                    clip: true
                    focus: root.open && !root.floods
                    cursorDelegate: Rectangle { width: 12; color: Theme.main; visible: compactInput.cursorVisible }
                    onTextChanged: root.query = text
                    Keys.onPressed: event => root.nav(event)
                    MText {
                        visible: !compactInput.text
                        anchors.verticalCenter: parent.verticalCenter
                        text: "TYPE TO SEARCH"
                        font: compactInput.font; color: Qt.alpha(Theme.ink, 0.2)
                    }
                }
                Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: Qt.alpha(Theme.main, 0.4) }
            }

            // calculator
            RowLayout {
                visible: root.calcMode
                Layout.fillWidth: true
                MText { text: "="; font.family: Theme.micro; color: Theme.main }
                Headline { text: root.calcResult || "—"; font.pixelSize: 40; color: root.calcResult ? Theme.ink : Qt.alpha(Theme.ink, 0.4) }
                Item { Layout.fillWidth: true }
                MText { visible: !!root.calcResult; text: "⏎ COPY"; font.family: Theme.micro; color: Theme.main }
            }

            // results: a list (palette, column) or tiles side by side (drop)
            GridLayout {
                visible: !root.calcMode && root.results.length > 0
                Layout.fillWidth: true
                columns: compact.drop ? root.limit : 1
                rowSpacing: 2; columnSpacing: 6
                Repeater {
                    model: root.calcMode ? [] : root.results
                    Rectangle {
                        id: hit
                        required property var modelData
                        required property int index
                        readonly property bool active: index === root.current
                        Layout.fillWidth: true
                        Layout.preferredWidth: compact.drop ? 1 : -1      // tiles share the row evenly
                        Layout.preferredHeight: compact.drop ? 112 : 46
                        color: active ? Theme.main : "transparent"
                        border.color: compact.drop && !active ? Qt.alpha(Theme.main, 0.25) : "transparent"
                        IconImage {
                            id: ico
                            visible: hit.modelData.kind !== "emoji" && source != ""
                            x: compact.drop ? (parent.width - implicitSize) / 2 : 10
                            y: compact.drop ? 14 : (parent.height - implicitSize) / 2
                            implicitSize: compact.drop ? 48 : 28
                            source: Quickshell.iconPath(hit.modelData.icon, true)
                        }
                        MText {
                            visible: hit.modelData.kind === "emoji"
                            x: compact.drop ? (parent.width - width) / 2 : 10
                            y: compact.drop ? 14 : (parent.height - height) / 2
                            text: hit.modelData.char || ""
                            font.pixelSize: compact.drop ? 40 : 24
                        }
                        // name (+ what it is, in a list)
                        Column {
                            x: compact.drop ? 8 : 50
                            width: parent.width - x - (compact.drop ? 8 : 70)
                            y: compact.drop ? 72 : (parent.height - height) / 2
                            MText {
                                width: parent.width
                                raw: hit.modelData.name; maxLength: 80
                                elide: Text.ElideRight
                                horizontalAlignment: compact.drop ? Text.AlignHCenter : Text.AlignLeft
                                font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: compact.drop ? 13 : 17
                                font.capitalization: Font.AllUppercase
                                color: hit.active ? Theme.bg : Theme.ink
                            }
                            MText {
                                visible: !compact.drop && !!hit.modelData.genericName
                                width: parent.width
                                raw: hit.modelData.genericName || ""; maxLength: 60
                                elide: Text.ElideRight
                                font.family: Theme.micro; font.capitalization: Font.AllUppercase
                                color: hit.active ? Qt.alpha(Theme.bg, 0.7) : Qt.alpha(Theme.ink, 0.45)
                            }
                        }
                        MText {
                            visible: !compact.drop
                            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                            text: hit.active ? "⏎" : String(hit.index + 1).padStart(2, "0")
                            font.family: Theme.micro
                            color: hit.active ? Theme.bg : Qt.alpha(Theme.ink, 0.35)
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: root.current = hit.index
                            onClicked: { root.current = hit.index; root.run(); }
                        }
                    }
                }
            }
            MText {
                visible: !root.calcMode && root.results.length === 0
                text: "NO MATCH // = CALC  : EMOJI  > WINDOWS"
                font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.5)
            }
        }
    }

    Cut { id: cut }
    // one or two frames of a pattern flash as it opens, the video's hard-cut punctuation
    Interstitial { id: openFlash; Connections { target: root; function onOpenChanged() { if (root.open && root.floods) openFlash.flash(); } } }
}
