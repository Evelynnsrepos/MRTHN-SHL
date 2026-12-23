import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// Cold-start sequence, once per login. It opens the way the video does: one dot in the middle,
// registration squares around it, a hairline through the dot that opens into rings. Then system checks
// decode line by line, a load bar draws, the name slams in, a pattern frame cuts, and a color flood
// wipes it all away. Click skips it.
// Skipped when motion is off, during perf runs, or when the shell restarts in the same session.
Scope {
    id: root
    property bool run: false
    readonly property string mark: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/mrthn-shl-booted-" + (Quickshell.env("WAYLAND_DISPLAY") || "wayland-0")

    FileView {
        id: markFile
        path: root.mark
        printErrors: false
        // "once" (default): only a missing file means a fresh login. "always": every start. "never": skip.
        onLoadFailed: if (Config.timings.boot === "once") root.start()
        onLoaded: if (Config.timings.boot === "always") root.start()
    }
    function start(now) {              // now: asked for in settings
        if (Theme.motionOn && !Perf.running && (now || Config.timings.boot !== "never")) { run = true; markFile.setText("1"); }
    }

    Variants {
        model: root.run ? Quickshell.screens : []
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "mrthn-boot"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            property int step: 0
            property bool started: false            // the opening is done, checks may run
            readonly property var checks: [
                ["COMPOSITOR LINK", Compositor.connected ? Compositor.kind.toUpperCase() : "SEARCHING"],
                ["OUTPUT " + (modelData.name || "?"), modelData.width + "×" + modelData.height],
                ["AUDIO BUS", Audio.ready ? "ONLINE" : "ABSENT"],
                ["MESSAGE DAEMON", "LISTENING"],
                ["SESSION LOCK", "ARMED"],
                ["CHANNEL", Config.channel]
            ]

            property bool squaresOuter: false
            property bool squaresInner: false
            function finish() { if (stage.progress > 0 && !stage.hiding) { flood.flood(260); out.start(); } }

            Wipe {
                id: stage
                anchors.fill: parent
                dir: "up"
                progress: 1
                barColor: Theme.main
                onFinished: if (hiding) root.run = false

                Rectangle { anchors.fill: parent; color: Theme.bg }
                Scanlines { anchors.fill: parent; strength: 0.14 }

                // the opening: rings out of one point, framed by registration squares
                Orbit {
                    id: orbit
                    anchors.centerIn: parent
                    width: Math.min(parent.width, parent.height) * 0.62; height: width
                    rings: 7
                    progress: 0
                    opacity: win.started ? 0.3 : 1
                    Behavior on opacity { NumberAnimation { duration: Theme.dur(Theme.tSlow) } }
                }
                Repeater {
                    // outer four, then the inner four closer in
                    model: [[0.09, 0.22, 0], [0.91, 0.22, 0], [0.09, 0.8, 0], [0.91, 0.8, 0],
                            [0.37, 0.37, 1], [0.63, 0.37, 1], [0.37, 0.63, 1], [0.63, 0.63, 1]]
                    Rectangle {
                        required property var modelData
                        readonly property real sz: modelData[2] ? win.width * 0.016 : win.width * 0.05
                        x: win.width * modelData[0] - sz / 2; y: win.height * modelData[1] - sz / 2
                        width: sz; height: sz
                        color: "transparent"; border.color: Theme.alarm; border.width: 2
                        visible: modelData[2] ? win.squaresInner : win.squaresOuter
                        Rectangle { anchors.centerIn: parent; width: 2; height: 2; color: Theme.alarm }
                    }
                }

                Column {
                    visible: win.started
                    x: parent.width * 0.12; y: parent.height * 0.22
                    width: parent.width * 0.6
                    spacing: 6
                    MText { text: "COLD START // " + Qt.formatDateTime(new Date(), "yyyy.MM.dd hh:mm:ss"); font.family: Theme.micro; color: Theme.main }
                    Item { width: 1; height: 10 }
                    Repeater {
                        model: win.checks
                        Row {
                            required property var modelData
                            required property int index
                            visible: index < win.step
                            spacing: 0
                            ScrambleText {
                                id: key
                                width: 260
                                target: parent.modelData[0]
                                font.family: Theme.micro; color: Theme.ink
                                Component.onCompleted: play()
                            }
                            MText { text: "...... "; font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.35) }
                            ScrambleText {
                                target: parent.modelData[1]
                                maxLength: 40
                                font.family: Theme.micro; color: Theme.main
                                Component.onCompleted: play()
                            }
                            onVisibleChanged: if (visible) { key.play(); }
                        }
                    }
                    Item { width: 1; height: 16 }
                    Rectangle {
                        width: parent.width; height: 6
                        color: Qt.alpha(Theme.main, 0.15)
                        Draw { id: bar; anchors.fill: parent; from: "left"; progress: 0 }
                    }
                    MText {
                        text: "LOAD " + String(Math.round(bar.progress * 100)).padStart(3, "0") + "%"
                        font.family: Theme.micro; color: Theme.main
                    }
                }

                Glitch {
                    id: glitch
                    anchors { right: parent.right; rightMargin: parent.width * 0.08; bottom: parent.bottom; bottomMargin: parent.height * 0.12 }
                    width: name.implicitWidth; height: name.implicitHeight
                    Headline {
                        id: name
                        text: "MRTHN.SHL"
                        font.pixelSize: Math.min(220, win.height * 0.2)
                        color: Theme.main
                        opacity: 0
                    }
                }

                MouseArea { anchors.fill: parent; onClicked: win.finish() }
            }
            Flood { id: flood; anchors.fill: parent; color: Theme.palette.blue }

            Timer {
                interval: Math.max(1, Theme.dur(120)); repeat: true
                running: root.run && win.started && win.step < win.checks.length
                onTriggered: win.step++
            }
            SequentialAnimation {
                running: root.run
                ScriptAction { script: orbit.play(180, 1000) }
                PauseAnimation { duration: Theme.dur(260) }
                PropertyAction { target: win; property: "squaresOuter"; value: true }
                PauseAnimation { duration: Theme.dur(180) }
                PropertyAction { target: win; property: "squaresInner"; value: true }
                PauseAnimation { duration: Theme.dur(820) }
                ScriptAction { script: { win.started = true; bar.play(1100); } }
                PauseAnimation { duration: Theme.dur(950) }
                ScriptAction { script: { name.opacity = 1; cut.cut(2); glitch.hit(); } }
                PauseAnimation { duration: Theme.dur(900) }
                ScriptAction { script: { flash.flash("dots", 3); win.finish(); } }
            }
            SequentialAnimation {
                id: out
                PauseAnimation { duration: Theme.dur(280) }
                ScriptAction { script: stage.hide(300) }
                NumberAnimation { target: flood; property: "opacity"; to: 0; duration: Theme.dur(320) }
            }
            Cut { id: cut }
            Interstitial { id: flash; color: Theme.alarm }
        }
    }
}
