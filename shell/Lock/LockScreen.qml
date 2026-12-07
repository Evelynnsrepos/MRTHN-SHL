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

    readonly property string pamService: Quickshell.env("MRTHN_PAM_SERVICE") || "login"
    // Refuse to lock when the PAM service file is missing: a lock nobody can open is worse than none.
    readonly property bool canLock: pamFile.loaded

    function lock() {
        if (locked) return true;
        if (!canLock) { console.warn("lock refused: /etc/pam.d/" + pamService + " not found"); return false; }
        password = ""; status = "idle"; message = ""; locked = true;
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
                root.status = "granted";        // doors open, then openTimer unlocks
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

    // The only place that unlocks: runs once the doors have opened after a successful PAM result.
    Timer {
        id: openTimer
        interval: Theme.dur(380 + 520)
        onTriggered: if (root.status === "granted") { root.status = "idle"; root.locked = false; }
    }
    onStatusChanged: if (status === "granted") openTimer.restart()

    WlSessionLock {
        id: session
        locked: root.locked

        WlSessionLockSurface {
            id: surface
            color: Theme.bg
            property real doors: 0          // 0 open .. 1 shut
            Component.onCompleted: doorAnim.start()
            NumberAnimation { id: doorAnim; target: surface; property: "doors"; from: 0; to: 1; duration: Theme.dur(520); easing.type: Easing.OutQuart }
            SequentialAnimation {
                id: openAnim
                PauseAnimation { duration: Theme.dur(380) }
                NumberAnimation { target: surface; property: "doors"; to: 0; duration: Theme.dur(520); easing.type: Easing.InOutQuart }
            }
            Connections { target: root; function onStatusChanged() { if (root.status === "granted") { grantCut.cut(3); openAnim.restart(); } } }
            Cut { id: grantCut; color: Theme.main; z: 2000 }

            Item {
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

                // ── the doors: two halves slide shut, each carrying a giant repeated word ──
                Repeater {
                    model: 2
                    Rectangle {
                        id: door
                        required property int index
                        readonly property bool west: index === 0
                        width: surface.width / 2; height: surface.height
                        x: west ? -width * (1 - surface.doors) : surface.width / 2 + width * (1 - surface.doors)
                        color: west ? Qt.darker(Theme.palette.violet, 2.4) : Theme.palette.blue
                        clip: true
                        Column {
                            x: door.west ? -door.width * 0.12 : -door.width * 1.12
                            y: -door.height * 0.04
                            Repeater {
                                model: Math.ceil(door.height / (surface.height * 0.17)) + 1
                                MText {
                                    text: "SEALED_SESSION"
                                    font.family: Theme.headline; font.weight: Font.Black
                                    font.pixelSize: surface.height * 0.19
                                    font.variableAxes: ({ "wdth": 125 })
                                    lineHeight: 0.9
                                    color: door.west ? Theme.palette.violet : Qt.lighter(Theme.palette.blue, 1.35)
                                }
                            }
                        }
                    }
                }
                Rectangle { x: surface.width / 2 - 4; width: 8; height: surface.height * surface.doors; color: Theme.ink }

                // lattice over the doors, hairline banks on both halves, and a targeting frame that
                // closes in on the key ring once the doors meet
                MarkGrid { anchors.fill: parent; color: Theme.palette.paper; opacity: 0.14 * surface.doors }
                RuleBank { id: lockBankA; x: 0; y: surface.height * 0.72; width: surface.width * 0.42; rows: 8; seed: 13; color: Qt.alpha(Theme.palette.paper, 0.3) }
                RuleBank { id: lockBankB; x: surface.width * 0.58; y: surface.height * 0.08; width: surface.width * 0.42; rows: 8; seed: 2; from: "right"; color: Qt.alpha(Theme.palette.paper, 0.3) }
                Reticle {
                    id: lockReticle
                    x: glitch.x; y: glitch.y; width: glitch.width; height: glitch.height
                    rings: 3; gap: 22; progress: 0
                    color: root.status === "failed" || root.status === "error" ? Theme.alarm : Theme.palette.paper
                }
                Connections {
                    target: surface
                    function onDoorsChanged() {
                        if (surface.doors < 1 || lockReticle.progress > 0) return;
                        lockReticle.play(0, 420); lockBankA.play(60, 600); lockBankB.play(140, 600);
                    }
                }

                // ── key ring with the clock ──
                Glitch {
                    id: glitch
                    readonly property real r: Math.min(surface.width, surface.height) * 0.2
                    readonly property color tone: root.status === "failed" || root.status === "error" ? Theme.alarm : Theme.main
                    width: r * 2.2; height: width
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: surface.height * 0.38 - height / 2
                    opacity: surface.doors

                    Rectangle { anchors.fill: parent; radius: width / 2; color: Theme.bg }
                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            fillColor: "transparent"; strokeColor: Qt.alpha(Theme.ink, 0.15); strokeWidth: glitch.r * 0.1
                            strokeStyle: ShapePath.DashLine; dashPattern: [1, 0.6]
                            PathAngleArc { centerX: glitch.width / 2; centerY: glitch.height / 2; radiusX: glitch.r * 0.92; radiusY: glitch.r * 0.92; startAngle: -90; sweepAngle: 360 }
                        }
                        ShapePath {
                            fillColor: "transparent"; strokeColor: glitch.tone; strokeWidth: glitch.r * 0.1
                            strokeStyle: ShapePath.DashLine; dashPattern: [1, 0.6]
                            PathAngleArc {
                                centerX: glitch.width / 2; centerY: glitch.height / 2; radiusX: glitch.r * 0.92; radiusY: glitch.r * 0.92; startAngle: -90
                                sweepAngle: root.status === "checking" || root.status === "granted" ? 360 : 360 * Math.min(1, root.password.length / 12)
                                Behavior on sweepAngle { NumberAnimation { duration: Theme.dur(120) } }
                            }
                        }
                    }
                    Column {
                        anchors.centerIn: parent
                        Roll {
                            anchors.horizontalCenter: parent.horizontalCenter
                            value: Qt.formatTime(clock.date, "HH:mm")
                            family: Theme.headline; weight: Font.Black
                            pixelSize: glitch.r * 0.5
                            color: Theme.ink
                        }
                        MText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.status === "granted" ? "ACCESS GRANTED" : root.status === "checking" ? "VERIFYING KEY" : "KEY BUFFER " + String(Math.round(Math.min(1, root.password.length / 12) * 100)).padStart(3, "0") + "%"
                            font.family: Theme.micro
                            color: glitch.tone
                        }
                        MText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "YR " + Qt.formatDate(clock.date, "yyyy // MM.dd").toUpperCase()
                            font.family: Theme.micro
                            color: Qt.alpha(Theme.ink, 0.6)
                        }
                    }
                }

                // ── STAND BY card after a wrong password or an auth error ──
                Rectangle {
                    id: standby
                    readonly property bool show: root.status === "failed" || root.status === "error"
                    width: Math.min(surface.width * 0.5, 720); height: 128
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: glitch.y + glitch.height + 40
                    visible: show
                    color: Theme.palette.blue
                    border.color: Theme.ink
                    Repeater {
                        model: 2
                        Grid {
                            required property int index
                            columns: 2
                            x: index === 0 ? 16 : standby.width - width - 16
                            anchors.verticalCenter: parent.verticalCenter
                            Repeater {
                                model: 4
                                Rectangle {
                                    required property int index
                                    width: 40; height: 40
                                    color: index === 0 || index === 3 ? Theme.palette.paper : Theme.palette.blue
                                }
                            }
                        }
                    }
                    MText {
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 12 }
                        raw: root.status === "error" ? (root.message || "AUTH SERVICE ERROR") : "ATTEMPT " + String(root.failures).padStart(2, "0") + " // KEY REJECTED"
                        maxLength: 80
                        font.family: Theme.micro
                    }
                    Headline {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 18 }
                        text: "Stand by"
                        font.pixelSize: 54
                        color: Theme.palette.lime
                    }
                    Cut { id: refuse }
                }
                Connections {
                    target: root
                    function onFailuresChanged() { if (root.failures > 0) { refuse.cut(2); glitch.hit(); } }
                    function onStatusChanged() { if (root.status === "error") glitch.hit(); }
                }

                // ── typed key as blocks, never text ──
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: standby.y + (standby.visible ? standby.height + 24 : 0)
                    spacing: 5
                    opacity: surface.doors
                    Repeater {
                        model: Math.min(root.password.length, 40)
                        Rectangle { width: 10; height: 16; color: Theme.ink }
                    }
                    Rectangle {
                        width: 10; height: 16; color: Theme.main
                        SequentialAnimation on opacity {
                            loops: Animation.Infinite; running: root.locked && Theme.motionOn; alwaysRunToEnd: true   // stops visible when motion turns off
                            NumberAnimation { to: 0; duration: 0 } PauseAnimation { duration: 500 }
                            NumberAnimation { to: 1; duration: 0 } PauseAnimation { duration: 500 }
                        }
                    }
                }

                Rectangle {
                    anchors { bottom: parent.bottom; bottomMargin: 14; horizontalCenter: parent.horizontalCenter }
                    width: sub.implicitWidth + 24; height: sub.implicitHeight + 8
                    color: Theme.bg
                    opacity: surface.doors
                    MText {
                        id: sub
                        anchors.centerIn: parent
                        text: root.status === "checking" ? "—Verifying passphrase…—" : "—Awaiting passphrase…—"
                        font.pixelSize: 13
                    }
                }
            }
        }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.locked }
}
