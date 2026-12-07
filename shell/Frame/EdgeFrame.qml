import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// The desktop frame that replaces a bar: four black bands around each monitor with
// registration squares on the inner corners. Left: workspaces and the workspace name,
// printed sideways. Top: codes and status. Bottom: the focused window as a film subtitle,
// and the clock. Each band reserves its own space, so windows sit inside the frame.
Scope {
    id: root
    required property var modelData
    readonly property var screen: modelData
    readonly property string output: modelData.name
    property var history         // the History panel, set by shell.qml
    property var power           // the power menu, set by shell.qml
    property var dashboard       // the dashboard, set by shell.qml

    readonly property int top: 30
    readonly property int bottom: 30
    readonly property int left: 46
    readonly property int right: 30

    readonly property var workspaces: Compositor.workspacesFor(output)
    readonly property var activeWs: workspaces.find(w => w.isActive) || null
    readonly property string wsName: activeWs ? (activeWs.name || "Sector") + " // " + String(activeWs.idx).padStart(2, "0") : ""
    onWsNameChanged: { wsLabel.play(); leftGlitch.hit(); hud.flash(); }

    // ── top band: codes left, status right ──
    PanelWindow {
        id: topBand
        screen: root.screen
        anchors { top: true; left: true; right: true }
        implicitHeight: root.top
        exclusiveZone: root.top
        color: Theme.bg
        WlrLayershell.namespace: "mrthn-frame"
        WlrLayershell.layer: WlrLayer.Top

        Draw { id: topLine; from: "left"; height: 1; color: Qt.alpha(Theme.main, 0.35); anchors { left: parent.left; right: parent.right; bottom: parent.bottom } }
        Component.onCompleted: { topLine.play(600); codes.play(); }

        ScrambleText {
            id: codes
            anchors { left: parent.left; leftMargin: root.left + 16; verticalCenter: parent.verticalCenter }
            target: "MRTHN.SHL // " + root.output + (Compositor.refreshHz[root.output] ? " // " + Math.round(Compositor.refreshHz[root.output]) + "HZ" : "") + " // " + Compositor.kind.toUpperCase()
            font.family: Theme.micro; font.pixelSize: 11
            color: Theme.main
        }

        Row {
            anchors { right: parent.right; rightMargin: root.right + 16; verticalCenter: parent.verticalCenter }
            spacing: 8

            Row {
                spacing: 6
                anchors.verticalCenter: parent.verticalCenter
                Repeater {
                    model: SystemTray.items
                    IconImage {
                        id: trayIcon
                        required property var modelData
                        implicitSize: 16
                        source: modelData.icon
                        asynchronous: true
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                const item = trayIcon.modelData;
                                if (mouse.button === Qt.MiddleButton) item.secondaryActivate();
                                else if (mouse.button === Qt.RightButton || item.onlyMenu) {
                                    if (item.hasMenu) {
                                        const p = trayIcon.mapToItem(null, 0, trayIcon.height + 6);
                                        item.display(topBand, p.x, p.y);
                                    }
                                } else item.activate();
                            }
                            onWheel: wheel => trayIcon.modelData.scroll(wheel.angleDelta.y / 120, false)
                        }
                    }
                }
            }

            Chip {
                anchors.verticalCenter: parent.verticalCenter
                visible: Compositor.keyboardLayout !== ""
                label: Compositor.keyboardLayout.toUpperCase().slice(0, 12)
                onClicked: Compositor.nextKeyboardLayout()
            }
            Chip {
                anchors.verticalCenter: parent.verticalCenter
                visible: Audio.ready
                tone: Audio.muted ? Theme.alarm : Theme.main
                label: Audio.muted ? "MUTE" : "VOL " + String(Math.round(Audio.volume * 100)).padStart(3, "0")
                onClicked: Audio.toggleMute()
                WheelHandler { onWheel: e => Audio.step(e.angleDelta.y > 0 ? 0.05 : -0.05) }
            }
            Chip {
                anchors.verticalCenter: parent.verticalCenter
                visible: Audio.micMuted
                tone: Theme.alarm
                label: "MIC OFF"
                onClicked: Audio.toggleMic()
            }
            PixelDissolve {
                id: tag
                anchors.verticalCenter: parent.verticalCenter
                width: tagChip.implicitWidth; height: tagChip.implicitHeight
                Chip {
                    id: tagChip
                    tone: Notifs.dnd ? Qt.alpha(Theme.ink, 0.5) : Theme.main
                    selected: Notifs.unread > 0
                    label: Perf.running ? "PERF TEST" : (Notifs.dnd ? "DND" : "MSG " + String(Notifs.unread).padStart(2, "0"))
                    onClicked: if (root.history) root.history.open = !root.history.open
                }
                Connections {
                    target: Notifs
                    function onUnreadChanged() { if (Notifs.unread > 0) tag.replay(); }
                }
            }
            Chip {
                anchors.verticalCenter: parent.verticalCenter
                label: "SYS"
                selected: !!root.dashboard && root.dashboard.open
                onClicked: if (root.dashboard) root.dashboard.toggle()
            }
            Chip {
                anchors.verticalCenter: parent.verticalCenter
                label: "PWR"
                onClicked: if (root.power) root.power.toggle()
            }
        }

        // registration squares, inner corners; kept fully inside the band (a band window clips anything past its edge)
        Rectangle { x: root.left - 5; y: root.top - 9; width: 9; height: 9; color: "transparent"; border.color: Theme.main }
        Rectangle { x: parent.width - root.right - 4; y: root.top - 9; width: 9; height: 9; color: "transparent"; border.color: Theme.main }

        Scanlines { id: perfProbe; property real hz: Compositor.refreshHz[root.output] || 0; anchors.fill: parent; strength: 0.12 }
        FrameAnimation {
            running: Perf.running
            onTriggered: Perf.record(root.output, frameTime, perfProbe.hz)
        }
    }

    // ── bottom band: codes, subtitle, clock ──
    PanelWindow {
        screen: root.screen
        anchors { bottom: true; left: true; right: true }
        implicitHeight: root.bottom
        exclusiveZone: root.bottom
        color: Theme.bg
        WlrLayershell.namespace: "mrthn-frame"
        WlrLayershell.layer: WlrLayer.Top

        Draw { id: bottomLine; from: "right"; height: 1; color: Qt.alpha(Theme.main, 0.35); anchors { left: parent.left; right: parent.right; top: parent.top } }
        Component.onCompleted: bottomLine.play(600)

        MText {
            anchors { left: parent.left; leftMargin: root.left + 16; verticalCenter: parent.verticalCenter }
            text: "SEC " + String(root.workspaces.length).padStart(2, "0") + " // WIN " + String(Compositor.windowCount).padStart(3, "0")
            font.family: Theme.micro; font.pixelSize: 11
            color: Qt.alpha(Theme.ink, 0.55)
        }

        // The focused window, as the video's subtitles: "—title—"
        ScrambleText {
            id: subtitle
            readonly property string title: Compositor.focusedTitle
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width * 0.55)
            target: title ? "—" + title + "—" : ""
            maxLength: 140
            elide: Text.ElideMiddle
            font.pixelSize: 12
            color: Theme.ink
        }

        Row {
            anchors { right: parent.right; rightMargin: root.right + 16; verticalCenter: parent.verticalCenter }
            spacing: 8
            ScrambleText {
                id: clock
                target: Qt.formatDateTime(sysClock.date, "'YR' yyyy")
                font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 16
                color: Theme.ink
            }
            Roll {
                value: Qt.formatDateTime(sysClock.date, "hh:mm")
                family: Theme.headline; weight: Font.Black; pixelSize: 16
                color: Theme.ink
            }
        }

        Rectangle { x: root.left - 5; y: 0; width: 9; height: 9; color: "transparent"; border.color: Theme.main }
        Rectangle { x: parent.width - root.right - 4; y: 0; width: 9; height: 9; color: "transparent"; border.color: Theme.main }

        Timer {
            interval: 1200; repeat: true; running: Perf.running
            onTriggered: { tag.replay(); leftGlitch.hit(); clock.play(); subtitle.play(); wsLabel.play(); }
        }
    }

    // ── left band: workspaces and the sideways workspace name ──
    PanelWindow {
        screen: root.screen
        anchors { left: true; top: true; bottom: true }
        implicitWidth: root.left
        exclusiveZone: root.left
        color: Theme.bg
        WlrLayershell.namespace: "mrthn-frame"
        WlrLayershell.layer: WlrLayer.Top

        Glitch {
            id: leftGlitch
            anchors.fill: parent

            Column {
                anchors { top: parent.top; topMargin: root.top + 14; horizontalCenter: parent.horizontalCenter }
                spacing: 8
                Repeater {
                    model: root.workspaces
                    Rectangle {
                        required property var modelData
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 16
                        height: modelData.isActive ? 30 : 16
                        color: modelData.isActive ? Theme.main : "transparent"
                        border.color: modelData.isUrgent ? Theme.alarm : Theme.main
                        border.width: 1
                        Behavior on height { NumberAnimation { duration: Theme.dur(160); easing.type: Easing.OutCubic } }
                        Rectangle {
                            visible: !parent.modelData.isActive && parent.modelData.isOccupied
                            anchors { fill: parent; margins: 4 }
                            color: Theme.main
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Compositor.focusWorkspace(parent.modelData) }
                    }
                }
            }

            // sideways name, reading bottom to top
            Item {
                anchors { bottom: parent.bottom; bottomMargin: root.bottom + 14; horizontalCenter: parent.horizontalCenter }
                width: wsLabel.implicitHeight
                height: wsLabel.implicitWidth
                ScrambleText {
                    id: wsLabel
                    anchors.centerIn: parent
                    rotation: -90
                    target: root.wsName.toUpperCase()
                    maxLength: 40
                    font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 26
                    font.variableAxes: ({ "wdth": 125 })
                    color: Theme.main
                }
            }
        }
    }

    // ── right band: plain, notifications slide out from under it ──
    PanelWindow {
        screen: root.screen
        anchors { right: true; top: true; bottom: true }
        implicitWidth: root.right
        exclusiveZone: root.right
        color: Theme.bg
        WlrLayershell.namespace: "mrthn-frame"
        WlrLayershell.layer: WlrLayer.Top

        Item {
            anchors.centerIn: parent
            width: side.implicitHeight; height: side.implicitWidth
            MText {
                id: side
                anchors.centerIn: parent
                rotation: 90
                text: "SECURE LINE // 加密线路"
                font.family: Theme.micro; font.pixelSize: 10
                color: Qt.alpha(Theme.main, 0.6)
            }
        }
    }

    // ── workspace-switch HUD: a band sweeps across the screen carrying the new name ──
    PanelWindow {
        id: hud
        property bool ready: false          // not on startup
        function flash() {
            if (!ready || !Theme.motionOn || Perf.running) return;
            hudText.text = root.activeWs ? (root.activeWs.name || "Sector").toUpperCase() : "";
            band.show(Theme.tBase);
            idxIn.restart();
            hold.restart();
        }
        // the number rolls from the old sector to the new one once the strip is across
        property string idx: "00"
        Timer { id: idxIn; interval: Theme.dur(Theme.tBase); onTriggered: hud.idx = root.activeWs ? String(root.activeWs.idx).padStart(2, "0") : "00" }
        Timer { running: true; interval: 1500; onTriggered: { hud.idx = root.activeWs ? String(root.activeWs.idx).padStart(2, "0") : "00"; hud.ready = true; } }
        Timer { id: hold; interval: 900; onTriggered: band.hide(Theme.tBase) }

        screen: root.screen
        visible: band.progress > 0
        anchors { left: true; right: true }
        implicitHeight: 120
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region {}
        WlrLayershell.namespace: "mrthn-hud"
        WlrLayershell.layer: WlrLayer.Overlay

        Wipe {
            id: band
            anchors.fill: parent
            dir: "right"
            progress: 0
            barColor: Theme.accent
            Rectangle {
                anchors.fill: parent
                color: Theme.main
                // a hard block on the left edge, as on a cargo label
                Rectangle {
                    x: root.left; width: 150; height: parent.height
                    color: Theme.bg
                    MText {
                        anchors.centerIn: parent
                        text: "//"
                        font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 96
                        color: Theme.main
                    }
                }
                Roll {
                    anchors { right: parent.right; rightMargin: root.right + 40; verticalCenter: parent.verticalCenter }
                    value: hud.idx
                    family: Theme.headline; weight: Font.Black; pixelSize: 64
                    color: Theme.bg
                    duration: 420
                }
                MText {
                    anchors { left: parent.left; leftMargin: root.left + 180; top: parent.top; topMargin: 12 }
                    text: "SECTOR CHANGE // " + root.output
                    font.family: Theme.micro
                    color: Theme.bg
                }
                MText {
                    id: hudText
                    anchors.centerIn: parent
                    font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 72
                    font.variableAxes: ({ "wdth": 125 })
                    color: Theme.bg
                }
                Scanlines { anchors.fill: parent; strength: 0.14 }
            }
        }
    }

    SystemClock { id: sysClock; precision: SystemClock.Minutes }
}
