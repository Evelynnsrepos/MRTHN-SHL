import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// OPTICS: per-monitor brightness (DDC), night light, the idle chain and game mode in one console.
// Mod+F6 / `optics`, or a right click on the WAKE chip.
Console {
    id: root
    readonly property var cfg: Config.fileConfig
    word: "OPTICS"
    heading: "OPTICS // DISPLAY + IDLE"
    code: "IDLE " + Idle.state + " // " + (Display.nightOn ? "NIGHT " + cfg.nightLight.temperature + "K" : "DAYLIGHT")
    onOpened: if (cfg.brightness.ddc && !Display.outputs.length) Display.detect()

    component Head: MText { font.family: Theme.micro; color: Theme.accent; Layout.topMargin: 8 }
    component Note: MText { Layout.fillWidth: true; wrapMode: Text.Wrap; font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.5) }

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: col
            width: parent.width
            spacing: 6

            // ── brightness ──
            Head { text: "BRIGHTNESS // DDC/CI" }
            Repeater {
                model: root.cfg.brightness.ddc ? Display.outputs : []
                Rectangle {
                    required property string modelData
                    readonly property int lvl: Display.level(modelData)
                    Layout.fillWidth: true
                    implicitHeight: 46
                    color: modelData === Compositor.focusedOutput ? Qt.alpha(Theme.main, 0.1) : "transparent"
                    border.color: Qt.alpha(Theme.main, 0.3)
                    MText { x: 10; y: 6; raw: parent.modelData + (parent.modelData === Compositor.focusedOutput ? " // FOCUS" : ""); font.family: Theme.micro; color: Theme.ink }
                    MText { anchors { right: parent.right; rightMargin: 10 } y: 6; text: parent.lvl < 0 ? "READING…" : String(parent.lvl).padStart(3, "0") + "%"; font.family: Theme.micro; color: Theme.main }
                    Level {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
                        height: 12; max: 100; step: root.cfg.brightness.step; tone: Theme.accent
                        value: Math.max(0, parent.lvl)
                        onMoved: v => Display.set(parent.modelData, v)
                    }
                }
            }
            RowLayout {
                visible: root.cfg.brightness.ddc && Display.outputs.length > 1
                Chip { label: "ALL −"; onClicked: Display.stepAll(-1) }
                Chip { label: "ALL +"; onClicked: Display.stepAll(1) }
                Chip { label: "RESCAN"; onClicked: Display.detect() }
            }
            MText { visible: !!Display.error; raw: Display.error; font.family: Theme.micro; color: Theme.alarm }
            Note {
                visible: !root.cfg.brightness.ddc
                text: "OFF // TURN ON \"MONITOR BRIGHTNESS\" IN SETTINGS (MOD+F3, P-SYSTEM). NEEDS DDCUTIL + I2C ACCESS (NIXOS: hardware.i2c.enable)."
            }
            Chip { visible: !root.cfg.brightness.ddc; label: "ENABLE DDC"; tone: Theme.accent; onClicked: Config.save({ brightness: { ddc: true } }) }

            // ── night light ──
            Head { text: "NIGHT LIGHT // " + (Display.nightOn ? "WARM" : "OFF") }
            RowLayout {
                spacing: 6
                Repeater {
                    model: ["off", "on", "schedule"]
                    Chip { required property string modelData; label: modelData.toUpperCase(); selected: root.cfg.nightLight.mode === modelData; onClicked: Display.setNight(modelData) }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                MText { text: "WARMTH"; font.family: Theme.micro; color: Theme.ink }
                Level {
                    Layout.fillWidth: true; height: 12
                    // drawn warm-left: 6000 K at 0, 1500 K at full
                    max: 4500; step: 100; tone: Theme.alarm
                    value: 6000 - root.cfg.nightLight.temperature
                    onMoved: v => Config.save({ nightLight: { temperature: Math.round((6000 - v) / 100) * 100 } })
                }
                MText { text: root.cfg.nightLight.temperature + "K"; font.family: Theme.micro; color: Theme.main }
            }
            Note { text: "SCHEDULE // WARM FROM " + root.cfg.nightLight.from + " UNTIL " + root.cfg.nightLight.to + " (SETTINGS)" + (Session.simulated ? " // PREVIEW: NOT APPLIED" : "") }

            // ── idle ──
            Head { text: "IDLE CHAIN // " + Idle.state }
            Repeater {
                model: Idle.stages
                RowLayout {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    MText { text: "T+" + String(modelData.after).padStart(3, "0") + "M"; font.family: Theme.micro; color: Theme.main }
                    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.alpha(Theme.main, 0.4) }
                    MText { text: ({ lock: "LOCK", screensOff: "SCREENS OFF", suspend: "SUSPEND" })[modelData.action]; font.family: Theme.micro; color: Theme.ink }
                }
            }
            Note { visible: Idle.stages.length === 0; text: "NO IDLE ACTIONS // SET THEM IN SETTINGS (P-SYSTEM)" }
            RowLayout {
                spacing: 6
                Chip { label: Idle.keepAwake ? "WAKE ON" : "KEEP AWAKE"; selected: Idle.keepAwake; onClicked: Idle.keepAwake = !Idle.keepAwake }
                Chip { label: "LOCK NOW"; onClicked: Idle.act("lock") }
                Chip { label: "SCREENS OFF"; onClicked: Idle.act("screensOff") }
            }
            Note {
                text: (Idle.held ? "HELD BY // " + [Idle.keepAwake ? "WAKE" : "", Idle.cfg.awakeMedia && Idle.mediaPlaying ? "MEDIA" : "", Idle.cfg.awakeFullscreen && Idle.fullscreen ? "FULLSCREEN" : ""].filter(x => x).join(" + ") : "ARMED // APPS THAT INHIBIT IDLE STILL PAUSE IT")
                    + (Idle.cfg.lockBeforeSleep ? " // LOCKS BEFORE EVERY SLEEP" : "")
            }

            // ── game mode ──
            Head { text: "GAME MODE // " + (Notifs.gameQuiet ? "QUIET" : root.cfg.gameMode.quietFullscreen ? "STANDBY" : "OFF") }
            Note {
                text: root.cfg.gameMode.quietFullscreen
                    ? "FULLSCREEN WINDOWS HOLD POPUPS; THEY STILL LAND IN HISTORY" + (Notifs.heldDuringGame ? " // " + Notifs.heldDuringGame + " HELD" : "")
                    : "OFF // POPUPS SHOW OVER FULLSCREEN APPS"
            }
            Chip { label: root.cfg.gameMode.quietFullscreen ? "QUIET IN FULLSCREEN: ON" : "QUIET IN FULLSCREEN: OFF"; selected: root.cfg.gameMode.quietFullscreen; onClicked: Config.save({ gameMode: { quietFullscreen: !root.cfg.gameMode.quietFullscreen } }) }
        }
    }
}
