import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Pam
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// Lock screen on the ext-session-lock protocol: the compositor keeps the session locked even
// if this shell crashes, and only a successful PAM conversation sets `locked` back to false.
// PAM service: $MRTHN_PAM_SERVICE, default "login" (exists on NixOS without extra config).
Scope {
    id: root
    property bool locked: false
    property string password: ""
    property string status: "idle"         // idle | checking | granted | failed | error
    property string message: ""
    property int failures: 0
    property string lockedAt: ""

    readonly property string pamService: Quickshell.env("MRTHN_PAM_SERVICE") || "login"
    // Refuse to lock when the PAM service file is missing: a lock nobody can open is worse than none.
    readonly property bool canLock: pamFile.loaded

    function lock() {
        if (locked) return true;
        if (!canLock) { console.warn("lock refused: /etc/pam.d/" + pamService + " not found"); return false; }
        password = ""; status = "idle"; message = ""; lockedAt = Qt.formatTime(new Date(), "HH:mm"); locked = true;
        return true;
    }

    // Crash recovery: the lock state is kept in $XDG_RUNTIME_DIR. If the shell dies while locked,
    // niri keeps the session locked (red screen); the restarted shell reads "1" and locks again,
    // so the normal password prompt comes back instead of a dead end.
    // Per Wayland display, so a preview window never locks the real session.
    property bool relock: false
    onLockedChanged: stateFile.setText(locked ? "1" : "0")
    onRelockChanged: if (relock && canLock) { relock = false; lock(); }
    onCanLockChanged: if (relock && canLock) { relock = false; lock(); }
    FileView {
        id: stateFile
        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/mrthn-shl-locked-" + (Quickshell.env("WAYLAND_DISPLAY") || "wayland-0")
        printErrors: false
        onLoaded: if (text().trim() === "1") root.relock = true
    }

    FileView { id: pamFile; path: "/etc/pam.d/" + root.pamService; printErrors: false }

    function submit() {
        if (!locked || pam.active || password === "") return;
        status = "checking";
        message = "";
        pam.start();
    }

    PamContext {
        id: pam
        config: root.pamService
        onPamMessage: {
            if (responseRequired) {
                respond(root.password);
            } else if (messageIsError) {
                root.message = message;
            }
        }
        onCompleted: result => {
            root.password = "";
            if (result === PamResult.Success) {
                root.failures = 0;
                root.status = "granted";        // shutter closes, then openTimer unlocks
            } else {
                root.status = "failed";
                root.failures++;
            }
        }
        onError: error => {
            root.password = "";
            root.status = "error";
            root.message = root.message || "AUTH SERVICE ERROR " + error + " // RETRY OR USE A TTY";
        }
    }

    // The only place that unlocks: runs once the shutter has closed after a successful PAM result.
    Timer {
        id: openTimer
        interval: Theme.dur(380 + 140)
        onTriggered: if (root.status === "granted") { root.status = "idle"; root.locked = false; }
    }
    onStatusChanged: if (status === "granted") openTimer.restart()

    WlSessionLock {
        id: session
        locked: root.locked

        WlSessionLockSurface {
            id: surface
            color: Theme.bg
            // The word-wall doors are only a shutter now: they slam shut when the lock starts, then part
            // to show the field, and shut again on a good key just before the session opens.
            property real doors: 0          // 0 open .. 1 shut
            property bool ready: false      // the field has been revealed
            readonly property bool portrait: height > width
            readonly property real s: portrait ? Math.min(width / 1080, height / 1920) : Math.min(width / 1920, height / 1080)
            readonly property bool bad: root.status === "failed" || root.status === "error"
            readonly property color tone: bad ? Theme.alarm : Theme.main
            readonly property real fill: root.status === "checking" || root.status === "granted" ? 1 : Math.min(1, root.password.length / 12)

            Component.onCompleted: { Sys.watching++; shutIn.start(); }
            Component.onDestruction: Sys.watching = Math.max(0, Sys.watching - 1)
            SequentialAnimation {
                id: shutIn
                NumberAnimation { target: surface; property: "doors"; from: 0; to: 1; duration: Theme.dur(420); easing.type: Easing.OutQuart }
                PauseAnimation { duration: Theme.dur(160) }
                ScriptAction { script: surface.reveal() }
                NumberAnimation { target: surface; property: "doors"; to: 0; duration: Theme.dur(380); easing.type: Easing.InOutQuart }
            }
            NumberAnimation { id: shutOut; target: surface; property: "doors"; to: 1; duration: Theme.dur(380); easing.type: Easing.OutQuart }
            function reveal() {
                ready = true;
                bankA.play(120, 600); bankB.play(200, 600);
                link.play(160, 620);
                lead1.play(420, 380); lead2.play(500, 380);
                percent.play(300, 500);
            }
            Connections { target: root; function onStatusChanged() { if (root.status === "granted") { grantCut.cut(3); shutOut.restart(); } } }
            Cut { id: grantCut; color: Theme.main; z: 2000 }

            FileView { id: hostFile; path: "/etc/hostname"; printErrors: false }

            Item {
                id: field
                anchors.fill: parent
                focus: true
                Keys.onPressed: event => {
                    if (root.status === "checking" || root.status === "granted") { event.accepted = true; return; }
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.submit();
                    else if (event.key === Qt.Key_Escape) root.password = "";
                    else if (event.key === Qt.Key_Backspace) root.password = root.password.slice(0, -1);
                    else if (event.text && event.text.charCodeAt(0) >= 32 && root.password.length < 256) {
                        root.password += event.text;
                        if (root.status !== "idle") root.status = "idle";
                    }
                    event.accepted = true;
                }

                // geometry: clock column on the left, key ring on the right (stacked on a portrait screen)
                readonly property real s: surface.s
                readonly property real colX: (surface.portrait ? 90 : 120) * s
                readonly property real clockY: surface.portrait ? height * 0.1 : height * 0.2
                readonly property real r: 250 * s
                readonly property real cx: surface.portrait ? width / 2 : width * 0.765
                readonly property real cy: surface.portrait ? height * 0.66 : height * 0.546

                MarkGrid { anchors.fill: parent; color: Theme.ink; opacity: 0.12 }
                RuleBank { id: bankA; x: field.colX; y: field.height * 0.71; width: 600 * field.s; rows: 6; seed: 7; color: Qt.alpha(Theme.ink, 0.3); visible: !surface.portrait }
                RuleBank { id: bankB; x: field.width - 720 * field.s; y: 90 * field.s; width: 600 * field.s; rows: 4; seed: 3; from: "right"; color: Qt.alpha(surface.tone, 0.35) }
                Repeater {     // registration squares in two corners
                    model: 2
                    Rectangle {
                        required property int index
                        width: 96 * field.s; height: width
                        x: index === 0 ? 40 * field.s : field.width - width - 40 * field.s
                        y: index === 0 ? 80 * field.s : field.height - height - 80 * field.s
                        color: "transparent"; border.width: 2; border.color: surface.tone
                    }
                }
                MText {        // sideways outline word on the right edge
                    visible: !surface.portrait
                    raw: "Stand by"
                    font.family: Theme.headline; font.weight: Font.Black; font.capitalization: Font.AllUppercase
                    font.pixelSize: 120 * field.s; font.variableAxes: ({ "wdth": 125 })
                    color: "transparent"; style: Text.Outline; styleColor: Qt.alpha(surface.tone, 0.55)
                    elide: Text.ElideNone
                    rotation: 90; transformOrigin: Item.TopLeft
                    x: field.width - 40 * field.s; y: 96 * field.s
                }

                // ── clock column ──
                Column {
                    id: col
                    x: field.colX; y: field.clockY
                    spacing: 0
                    Row {
                        spacing: 14 * field.s
                        MText { raw: "SESSION // SEALED"; font.family: Theme.micro; font.pixelSize: 12 * Math.max(1, field.s); color: surface.tone }
                        MText { raw: "会话已封存"; font.family: Theme.cjk; font.pixelSize: 12 * Math.max(1, field.s); color: Qt.alpha(Theme.ink, 0.5) }
                    }
                    Row {
                        id: clockRow
                        readonly property real size: 250 * field.s
                        MText { raw: Qt.formatTime(clock.date, "HH"); font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: clockRow.size; font.variableAxes: ({ "wdth": 125 }); elide: Text.ElideNone }
                        MText { raw: ":"; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: clockRow.size; font.variableAxes: ({ "wdth": 125 }); color: surface.tone; elide: Text.ElideNone }
                        MText { raw: Qt.formatTime(clock.date, "mm"); font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: clockRow.size; font.variableAxes: ({ "wdth": 125 }); elide: Text.ElideNone }
                    }
                    MText {
                        raw: Qt.formatDate(clock.date, "ddd // yyyy.MM.dd").toUpperCase() + "    LOCKED " + root.lockedAt
                        font.family: Theme.micro; font.pixelSize: 12 * Math.max(1, field.s); color: Qt.alpha(Theme.ink, 0.5)
                    }
                    Item { width: 1; height: 24 * field.s }
                    Rectangle { id: rule; width: Math.min(640 * field.s, field.width - 2 * field.colX); height: 2; color: Theme.ink }
                    Item { width: 1; height: 18 * field.s }
                    Repeater {
                        model: [
                            ["USER", Quickshell.env("USER") || "?"],
                            ["HOST", (hostFile.text() || "?").trim()],
                            ["HELD", String(Notifs.history.length).padStart(2, "0") + " MESSAGES · CONTENTS HIDDEN"]
                        ]
                        Row {
                            required property var modelData
                            spacing: 24 * field.s
                            MText { raw: modelData[0]; font.family: Theme.micro; font.pixelSize: 12 * Math.max(1, field.s); color: Qt.alpha(Theme.ink, 0.5); width: 40 * Math.max(1, field.s) }
                            MText { raw: modelData[1]; maxLength: 64; font.family: Theme.micro; font.pixelSize: 12 * Math.max(1, field.s) }
                        }
                    }
                }

                // cable from the rule into the ring, solid as far as it has travelled
                Cable {
                    id: link
                    x1: col.x + rule.x + rule.width; y1: col.y + rule.y + 1
                    x2: surface.portrait ? field.cx : field.cx - field.r - 40 * field.s
                    y2: surface.portrait ? field.cy - field.r - 40 * field.s : field.cy
                    vertical: surface.portrait
                    split: 0.55; lineWidth: 1.5
                    color: surface.bad ? Theme.alarm : Theme.ink
                }

                // ── key ring ──
                Glitch {
                    id: ring
                    x: field.cx - width / 2; y: field.cy - height / 2
                    width: (field.r + 140 * field.s) * 2; height: width
                    readonly property real c: width / 2
                    readonly property real r: field.r

                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {     // outer hairline
                            fillColor: "transparent"; strokeColor: Qt.alpha(Theme.ink, 0.18); strokeWidth: 1
                            PathAngleArc { centerX: ring.c; centerY: ring.c; radiusX: ring.r + 70 * field.s; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
                        }
                        ShapePath {     // flat orbit through the ring
                            fillColor: "transparent"; strokeColor: Qt.alpha(Theme.ink, 0.14); strokeWidth: 1
                            PathAngleArc { centerX: ring.c; centerY: ring.c; radiusX: ring.r + 130 * field.s; radiusY: 70 * field.s; startAngle: 0; sweepAngle: 360 }
                        }
                        ShapePath {     // dotted segment on the left
                            fillColor: "transparent"; strokeColor: Theme.ink; strokeWidth: 2
                            strokeStyle: ShapePath.DashLine; dashPattern: [1, 2.5]
                            PathAngleArc { centerX: ring.c; centerY: ring.c; radiusX: ring.r + 46 * field.s; radiusY: radiusX; startAngle: 162; sweepAngle: 81 }
                        }
                        ShapePath {     // inner arc that follows the buffer
                            fillColor: "transparent"; strokeColor: surface.tone; strokeWidth: 2
                            PathAngleArc {
                                centerX: ring.c; centerY: ring.c; radiusX: ring.r - 22 * field.s; radiusY: radiusX; startAngle: -90
                                sweepAngle: surface.bad ? 359.9 : 359.9 * surface.fill
                                Behavior on sweepAngle { NumberAnimation { duration: Theme.dur(120) } }
                            }
                        }
                    }
                    Repeater {          // 72 ticks; lit ones show how full the key buffer is
                        model: 72
                        Rectangle {
                            required property int index
                            width: 7 * field.s; height: 34 * field.s
                            x: ring.c - width / 2; y: ring.c - ring.r - height
                            color: surface.bad || index < Math.round(surface.fill * 72) ? surface.tone : Qt.alpha(Theme.ink, 0.16)
                            transform: Rotation { origin.x: 3.5 * field.s; origin.y: ring.r + 34 * field.s; angle: index * 5 }
                        }
                    }
                    Column {
                        anchors.centerIn: parent
                        visible: !plate.show
                        MText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            raw: root.status === "granted" ? "ACCESS GRANTED" : root.status === "checking" ? "VERIFYING KEY" : "KEY BUFFER"
                            font.family: Theme.micro; font.pixelSize: 12 * Math.max(1, field.s); color: surface.tone
                        }
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            StepCounter {
                                id: percent
                                value: String(Math.round(surface.fill * 100)).padStart(3, "0")
                                font.weight: Font.Black; font.pixelSize: 110 * field.s; font.variableAxes: ({ "wdth": 125 })
                                elide: Text.ElideNone
                            }
                            MText { raw: "%"; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 44 * field.s; color: surface.tone; anchors.bottom: percent.bottom; anchors.bottomMargin: 14 * field.s }
                        }
                        MText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            raw: "VERIFY ON ENTER"
                            font.family: Theme.micro; font.pixelSize: 12 * Math.max(1, field.s); color: Qt.alpha(Theme.ink, 0.5)
                        }
                    }
                }

                // leaders out of the ring to two readouts
                Leader {
                    id: lead1
                    x1: field.cx - field.r * 0.7; y1: field.cy - field.r * 0.7
                    x2: surface.portrait ? field.width * 0.16 : field.cx - field.r * 1.36; y2: surface.portrait ? field.cy - field.r * 1.5 : 160 * field.s
                    color: Theme.ink
                }
                Column {
                    x: lead1.x2 + 20 * field.s; y: lead1.y2 - 50 * field.s
                    opacity: lead1.progress >= 1 ? 1 : 0
                    MText { raw: "UPTIME " + Sys.uptime + " H"; font.family: Theme.micro; font.pixelSize: 12 * Math.max(1, field.s) }
                    MText { raw: "运行"; font.family: Theme.cjk; font.pixelSize: 11 * Math.max(1, field.s); color: Qt.alpha(Theme.ink, 0.5) }
                }
                Leader {
                    id: lead2
                    x1: field.cx + field.r * 0.2; y1: field.cy + field.r
                    x2: surface.portrait ? field.width * 0.8 : field.cx - field.r * 1.4; y2: surface.portrait ? field.height * 0.94 : field.height - 120 * field.s
                    color: Theme.main
                }
                Column {
                    x: surface.portrait ? lead2.x2 - width - 20 * field.s : lead2.x2 - 140 * field.s; y: lead2.y2 + (surface.portrait ? -50 : 20) * field.s
                    opacity: lead2.progress >= 1 ? 1 : 0
                    MText { raw: "CHANNEL // " + Config.channel; font.family: Theme.micro; font.pixelSize: 12 * Math.max(1, field.s) }
                    MText { raw: "频道"; font.family: Theme.cjk; font.pixelSize: 11 * Math.max(1, field.s); color: Qt.alpha(Theme.ink, 0.5) }
                }

                // ── STAND BY plate over the ring after a wrong key or an auth error ──
                Rectangle {
                    id: plate
                    readonly property bool show: surface.bad
                    visible: show
                    width: Math.min(680 * field.s, field.width - 40); height: 150 * field.s
                    x: field.cx - width / 2; y: field.cy - height / 2
                    color: Theme.alarm
                    Repeater {          // checker pairs at both ends
                        model: 4
                        Rectangle {
                            required property int index
                            readonly property real u: 36 * field.s
                            width: u; height: u; color: Theme.bg
                            x: index < 2 ? 16 * field.s + index * u : plate.width - 16 * field.s - (4 - index) * u
                            y: index === 0 || index === 3 ? 16 * field.s : 16 * field.s + u
                        }
                    }
                    MText {
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 14 * field.s }
                        width: parent.width - 220 * field.s; horizontalAlignment: Text.AlignHCenter
                        raw: root.status === "error" ? (root.message || "AUTH SERVICE ERROR") : "ATTEMPT " + String(root.failures).padStart(2, "0") + " // KEY REJECTED"
                        maxLength: 80
                        font.family: Theme.micro; font.pixelSize: 12 * Math.max(1, field.s); color: Theme.bg
                    }
                    Headline {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 24 * field.s }
                        text: "Stand by"
                        font.pixelSize: 66 * field.s
                        color: Theme.bg
                    }
                    Cut { id: refuse }
                }
                Connections {
                    target: root
                    function onFailuresChanged() { if (root.failures > 0) { refuse.cut(2); ring.hit(); } }
                    function onStatusChanged() { if (root.status === "error") ring.hit(); }
                }

                // ── typed key as blocks, never text ──
                Row {
                    anchors.horizontalCenter: ring.horizontalCenter
                    y: field.cy + 96 * field.s
                    visible: !plate.show
                    spacing: 6 * field.s
                    Repeater {
                        model: Math.min(root.password.length, 40)
                        Rectangle { width: 11 * field.s; height: 18 * field.s; color: Theme.ink }
                    }
                    Rectangle {
                        width: 11 * field.s; height: 18 * field.s; color: surface.tone
                        SequentialAnimation on opacity {
                            loops: Animation.Infinite; running: root.locked && Theme.motionOn; alwaysRunToEnd: true   // stops visible when motion turns off
                            NumberAnimation { to: 0; duration: 0 } PauseAnimation { duration: 500 }
                            NumberAnimation { to: 1; duration: 0 } PauseAnimation { duration: 500 }
                        }
                    }
                }

                // letterbox with the subtitle line
                Rectangle { width: parent.width; height: 56 * field.s; color: Qt.darker(Theme.bg, 1.6) }
                Rectangle {
                    y: parent.height - height; width: parent.width; height: 56 * field.s; color: Qt.darker(Theme.bg, 1.6)
                    MText {
                        anchors.centerIn: parent
                        raw: root.status === "checking" ? "—Verifying passphrase…—" : surface.bad ? "—Passphrase rejected. Re-enter.—" : "—Awaiting passphrase…—"
                        font.pixelSize: 13
                    }
                }
            }

            // ── the shutter: two halves carrying a repeated word, over everything ──
            Repeater {
                model: 2
                Rectangle {
                    id: door
                    required property int index
                    readonly property bool west: index === 0
                    visible: surface.doors > 0
                    z: 1500
                    width: surface.width / 2; height: surface.height
                    x: west ? -width * (1 - surface.doors) : surface.width / 2 + width * (1 - surface.doors)
                    color: west ? Theme.main : Theme.accent
                    clip: true
                    Column {
                        x: door.west ? -door.width * 0.1 : -door.width * 1.1
                        y: -door.height * 0.04
                        Repeater {
                            model: Math.ceil(door.height / (surface.height * 0.17)) + 1
                            MText {
                                raw: "SEALED_SEALED_"
                                font.family: Theme.headline; font.weight: Font.Black
                                font.pixelSize: surface.height * 0.19
                                font.variableAxes: ({ "wdth": 125 })
                                lineHeight: 0.9
                                elide: Text.ElideNone
                                color: Qt.alpha(Theme.bg, 0.3)
                            }
                        }
                    }
                }
            }
            Rectangle { z: 1501; x: surface.width / 2 - 4; width: 8; height: surface.height * surface.doors; visible: surface.doors > 0; color: Theme.ink }
        }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.locked }
}
