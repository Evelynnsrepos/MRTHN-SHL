import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// Phase-0 style lab: pick fonts, tune colors, try every effect. Open with `mrthn-shl lab`.
FloatingWindow {
    id: root
    title: "MRTHN // STYLE LAB"
    implicitWidth: 1280
    implicitHeight: 860
    color: Theme.bg

    function playAll() {
        dissolve.replay();
        glitch.hit();
        ring.value = Math.random();
        year.value = 2400 + Math.floor(Math.random() * 500);
        scramble.play();
    }

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight + 48
        clip: true

        ColumnLayout {
            id: col
            x: 24; y: 24
            width: root.width - 48
            spacing: 22

            // Header
            RowLayout {
                spacing: 14
                Headline { text: "Style lab"; font.pixelSize: 44; color: Theme.main }
                MText { text: "样式 // 实验"; font.family: Theme.cjk; font.pixelSize: 18; color: Theme.ink; Layout.alignment: Qt.AlignBottom }
                Item { Layout.fillWidth: true }
                MText { text: "COMPOSITOR " + Compositor.kind.toUpperCase() + (Compositor.connected ? " // LINKED" : " // NO LINK"); font.family: Theme.micro; color: Compositor.connected ? Theme.main : Theme.alarm }
            }

            MText {
                visible: Config.warnings.length > 0
                text: "CONFIG: " + Config.warnings.join(" / ")
                color: Theme.alarm
                Layout.fillWidth: true
                wrapMode: Text.Wrap
            }

            // Channel + intensity
            RowLayout {
                spacing: 6
                MText { text: "CHANNEL"; font.family: Theme.micro; color: Theme.ink; Layout.preferredWidth: 90 }
                Repeater {
                    model: Config.channels
                    Chip {
                        required property string modelData
                        label: modelData
                        tone: Theme.channels[modelData].main
                        selected: Config.channel === modelData
                        onClicked: { Config.setChannel(modelData); root.playAll(); }
                    }
                }
                Item { width: 24 }
                MText { text: "INTENSITY"; font.family: Theme.micro; color: Theme.ink }
                Repeater {
                    model: Config.intensities
                    Chip {
                        required property string modelData
                        label: modelData.toUpperCase()
                        selected: Config.intensity === modelData
                        onClicked: Config.setIntensity(modelData)
                    }
                }
            }

            // Palette
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: Object.keys(Theme.palette)
                    Rectangle {
                        required property string modelData
                        width: 112; height: 64
                        color: Theme.palette[modelData]
                        border.color: Qt.alpha(Theme.ink, 0.3)
                        MText {
                            anchors { left: parent.left; bottom: parent.bottom; margins: 6 }
                            text: parent.modelData.toUpperCase() + "\n" + Theme.palette[parent.modelData]
                            font.family: Theme.micro; font.pixelSize: 10
                            color: parent.modelData === "void" || parent.modelData === "blue" || parent.modelData === "violet" ? "#F2F2EE" : "#050507"
                        }
                    }
                }
            }

            // Fonts: click a headline candidate to use it everywhere
            Frame {
                Layout.fillWidth: true
                implicitHeight: fonts.implicitHeight + 28
                ColumnLayout {
                    id: fonts
                    x: 14; y: 14
                    width: parent.width - 28
                    spacing: 10
                    MText { text: "HEADLINE CANDIDATES // CLICK TO PICK"; font.family: Theme.micro; color: Theme.main }
                    Repeater {
                        model: Theme.headlineCandidates
                        Item {
                            id: cand
                            required property string modelData
                            Layout.fillWidth: true
                            implicitHeight: candCol.implicitHeight
                            clip: true
                            Column {
                                id: candCol
                                MText { text: (Theme.headline === cand.modelData ? "▶ " : "") + cand.modelData; font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.6) }
                                Headline {
                                    font.family: cand.modelData
                                    text: "Incoming transmission 2472"
                                    font.pixelSize: 30
                                    color: Theme.headline === cand.modelData ? Theme.main : Theme.ink
                                }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Theme.headline = cand.modelData }
                        }
                    }
                    MText { text: "—Signal acquired. Stand by for transfer."; font.family: Theme.mono; font.pixelSize: 15 }
                    MText { text: "023 820 320 // SDR37 // 0E00ET C2092EE/005.S"; font.family: Theme.micro; font.pixelSize: 11; color: Theme.main }
                }
            }

            // Effects
            RowLayout {
                spacing: 10
                MText { text: "EFFECTS"; font.family: Theme.micro; color: Theme.ink }
                Chip { label: "PLAY ALL"; selected: true; onClicked: root.playAll() }
                Chip { label: "DISSOLVE"; onClicked: dissolve.replay() }
                Chip { label: "GLITCH"; onClicked: glitch.hit() }
                Chip { label: "RING"; onClicked: ring.value = Math.random() }
                Chip { label: "TYPE"; onClicked: scramble.play() }
            }

            RowLayout {
                spacing: 24
                Layout.fillWidth: true

                // Notification-style card: dissolve + glitch + scanlines together
                Glitch {
                    id: glitch
                    implicitWidth: 520; implicitHeight: 190
                    PixelDissolve {
                        id: dissolve
                        anchors.fill: parent
                        Rectangle { anchors.fill: parent; color: Theme.main }
                        Frame {
                            anchors { fill: parent; margins: 10 }
                            color: "#050507"
                            Headline { x: 14; y: 30; text: "Incoming signal"; font.pixelSize: 26; color: Theme.main }
                            MText { x: 14; y: 10; text: "SECURE LINE // 加密"; font.family: Theme.micro; font.pixelSize: 11; color: "#F2F2EE" }
                            ScrambleText {
                                id: scramble
                                x: 14; y: 74
                                width: parent.width - 28
                                target: "—Runner unit online. Liminal buffer nominal."
                                color: "#F2F2EE"
                                font.pixelSize: 14
                            }
                            MText { x: 14; anchors.bottom: parent.bottom; anchors.bottomMargin: 12; text: "DME // 0e00ET C2092EE/005.S"; font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha("#F2F2EE", 0.6) }
                        }
                    }
                    Scanlines { anchors.fill: parent; strength: 0.2 }
                }

                RingMeter { id: ring; width: 150; height: 150; value: 0.26; label: "BUFFER" }

                Column {
                    spacing: 2
                    MText { text: "YEAR"; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 22; color: Theme.accent }
                    RollingNumber { id: year; value: 2472; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 64; color: Theme.main }
                }
            }

            // Live compositor data (proves the niri backend)
            Frame {
                Layout.fillWidth: true
                implicitHeight: 96
                Column {
                    x: 14; y: 14; spacing: 8
                    MText { text: "WORKSPACES // " + Compositor.kind.toUpperCase(); font.family: Theme.micro; color: Theme.main }
                    Row {
                        spacing: 18
                        Repeater {
                            model: Quickshell.screens
                            Row {
                                required property var modelData
                                spacing: 4
                                MText { text: parent.modelData.name; font.family: Theme.micro; color: Theme.ink }
                                Repeater {
                                    model: Compositor.workspacesFor(parent.modelData.name)
                                    Rectangle {
                                        required property var modelData
                                        width: 14; height: 14
                                        color: modelData.isActive ? Theme.main : (modelData.isOccupied ? Qt.alpha(Theme.ink, 0.5) : "transparent")
                                        border.color: Theme.main
                                    }
                                }
                            }
                        }
                    }
                    MText { raw: "FOCUS // " + (Compositor.focusedTitle || "—"); maxLength: 120; color: Qt.alpha(Theme.ink, 0.75) }
                }
            }
        }
    }
}
