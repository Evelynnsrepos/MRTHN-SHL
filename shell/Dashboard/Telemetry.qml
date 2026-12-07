import QtQuick
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// The space under the dashboard panel: a core that grows out of one point, leader lines fanning out
// from it to live readouts, hairline banks and a mark lattice behind, a sideways outline word on the
// edge. Lines first, numbers after them, as in the video.
Item {
    id: root
    property bool open: false
    property real fieldTop: 0               // where the panel ends
    property real panelLeft: 0
    readonly property real fieldH: height - fieldTop
    readonly property real cx: width * 0.34
    readonly property real cy: fieldTop + fieldH * 0.52
    readonly property real coreR: Math.min(fieldH * 0.3, 190)
    readonly property var figures: [
        { key: "cpu",  label: "CPU // LOAD",   twin: "处理器", unit: "%",  fx: 0.10, fy: 0.16 },
        { key: "mem",  label: "MEM // USED",   twin: "内存",   unit: "%",  fx: 0.60, fy: 0.14 },
        { key: "load", label: "QUEUE // 1M",   twin: "队列",   unit: "",   fx: 0.74, fy: 0.50 },
        { key: "up",   label: "UPTIME // HRS", twin: "运行",   unit: "H",  fx: 0.58, fy: 0.84 },
        { key: "msg",  label: "MSG // HELD",   twin: "消息",   unit: "",   fx: 0.08, fy: 0.80 }
    ]
    function value(k) {
        return k === "cpu" ? Sys.cpu : k === "mem" ? Sys.mem : k === "load" ? Sys.load.toFixed(2)
             : k === "up" ? Sys.uptime : Notifs.history.length;
    }
    onOpenChanged: {
        if (open) {
            Sys.watching++;
            core.play(80, 900);
            for (let j = 0; j < harness.count; j++) harness.itemAt(j).play(300 + j * 70, 600);
            bankL.play(150, 700); bankR.play(260, 700);
            for (let i = 0; i < fan.count; i++) fan.itemAt(i).play(420 + i * 60);
        } else Sys.watching = Math.max(0, Sys.watching - 1);
    }
    Component.onDestruction: if (open) Sys.watching = Math.max(0, Sys.watching - 1)

    opacity: open ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.dur(Theme.tFast) } }

    Rectangle { anchors.fill: parent; color: Qt.alpha(Theme.bg, 0.72) }
    MarkGrid { anchors.fill: parent; color: Theme.main; opacity: 0.18 }
    RuleBank {
        id: bankL
        x: 0; y: root.fieldTop + root.fieldH * 0.22; width: root.width * 0.3
        rows: 9; seed: 3; color: Qt.alpha(Theme.main, 0.35)
    }
    RuleBank {
        id: bankR
        x: root.width * 0.62; y: root.fieldTop + root.fieldH * 0.58; width: root.width * 0.38
        rows: 7; seed: 11; from: "right"; color: Qt.alpha(Theme.accent, 0.3)
    }
    MText {     // sideways outline word on the right edge
        raw: "TELEMETRY"
        font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: Math.min(root.fieldH * 0.16, 140)
        color: "transparent"; style: Text.Outline; styleColor: Qt.alpha(Theme.main, 0.55)
        elide: Text.ElideNone
        rotation: 90; transformOrigin: Item.TopLeft
        x: root.width - 12; y: root.fieldTop + 30
    }

    // harness: cables from the panel's bottom edge down into the core; solid as far as they have
    // travelled, dotted for the rest
    Repeater {
        id: harness
        model: [0.08, 0.3, 0.55, 0.82]
        Cable {
            required property real modelData
            required property int index
            x1: root.panelLeft + (root.width - root.panelLeft) * modelData; y1: root.fieldTop
            x2: root.cx + (index - 1.5) * 14; y2: root.cy - root.coreR
            vertical: true
            split: 0.55 + index * 0.1
            lineWidth: 1.5
            color: index === 2 ? Theme.accent : Qt.alpha(Theme.main, 0.8)
        }
    }
    Orbit {
        id: core
        x: root.cx - root.coreR; y: root.cy - root.coreR
        width: root.coreR * 2; height: root.coreR * 2
        rings: 5
    }
    MText {
        anchors { horizontalCenter: core.horizontalCenter; top: core.bottom; topMargin: 10 }
        raw: "CORE // SYS"
        font.family: Theme.micro; font.pixelSize: 10; color: Theme.main
        opacity: core.progress >= 1 ? 1 : 0
    }

    Repeater {
        id: fan
        model: root.figures
        Item {
            id: fig
            required property var modelData
            required property int index
            readonly property real tx: root.width * modelData.fx
            readonly property real ty: root.fieldTop + root.fieldH * modelData.fy
            function play(delay) { lead.play(delay, 380); count.play(delay + 520, 600); }
            Leader {
                id: lead
                // from the core's edge, not its centre, so the fan reads as leaving the rings
                readonly property real a: Math.atan2(fig.ty - root.cy, fig.tx - root.cx)
                x1: root.cx + Math.cos(a) * root.coreR * 0.2; y1: root.cy + Math.sin(a) * root.coreR * 0.2
                x2: fig.tx; y2: fig.ty
                color: fig.index === 0 ? Theme.accent : Theme.main
            }
            Column {
                // on the far side of the mark from the core, so the line never crosses the numbers
                readonly property bool leftSide: fig.tx < root.cx
                x: leftSide ? fig.tx - 18 - width : fig.tx + 18; y: fig.ty - 6
                opacity: lead.progress >= 1 ? 1 : 0
                spacing: 0
                MText { raw: fig.modelData.label; font.family: Theme.micro; font.pixelSize: 10; color: Theme.main }
                Row {
                    spacing: 4
                    StepCounter {
                        id: count
                        value: root.value(fig.modelData.key)
                        font.pixelSize: 44; font.weight: Font.Black
                        color: Theme.ink
                    }
                    MText { raw: fig.modelData.unit; font.family: Theme.headline; font.pixelSize: 20; font.weight: Font.Black; color: Theme.main; anchors.bottom: count.bottom; anchors.bottomMargin: 6 }
                }
                MText { raw: fig.modelData.twin; font.family: Theme.cjk; font.pixelSize: 11; color: Qt.alpha(Theme.ink, 0.55) }
            }
        }
    }
}
