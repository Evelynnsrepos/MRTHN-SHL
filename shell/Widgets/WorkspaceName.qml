import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects
import "../Services/layout.js" as LayoutJs

// The active workspace's label in the chosen style (screens.wsLabels), e.g. "WORK // 03" or "第三区画". Sideways on a vertical edge, as in the frame.
// Option: size (font px); default 26 on a band, else fits the edge. With a workspace look other than
// "band" (screens.wsLook) the look's indicator sits in front of the name, so bars without the
// workspaces widget (the instrument preset) show it too.
WidgetBase {
    id: root
    // not when the same edge already has the workspaces widget
    readonly property bool lead: !vertical && Config.screens.wsLook !== "band"
        && !(edge && ["start", "center", "end"].some(k => (edge.spec[k] || []).some(w => (w.id || w) === "workspaces")))
    readonly property int px: opt("size", edge && edge.band ? 26 : look === "console" ? 30 : Math.max(11, Math.round(thick * 0.42)))
    readonly property bool plate: look === "plate" && !vertical
    implicitWidth: plate ? plateBox.width : t.implicitWidth + (lead ? ind.width + 10 : 0)
    implicitHeight: plate ? thick : Math.max(t.implicitHeight, lead ? ind.height : 0)
    // plate look: a solid block, the workspace number big, its name and kanji stacked beside it
    Rectangle {
        id: plateBox
        visible: root.plate
        width: plateRow.implicitWidth + 28; height: root.thick
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.main
        Row {
            id: plateRow
            x: 14; anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            MText {
                anchors.verticalCenter: parent.verticalCenter
                text: root.frame && root.frame.activeWs ? String(root.frame.activeWs.idx).padStart(2, "0") : ""
                font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: Math.round(root.thick * 0.65); color: Theme.bg
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                MText { raw: root.frame && root.frame.activeWs ? (root.frame.activeWs.name || "Sector").toUpperCase() : ""; maxLength: 24; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 13; color: Theme.bg }
                MText { text: root.frame && root.frame.activeWs ? LayoutJs.cjkNumber(root.frame.activeWs.idx) + "区" : ""; font.family: Theme.kanji; font.pixelSize: 11; color: Theme.bg }
            }
        }
    }
    Loader {
        id: ind
        active: root.lead && !root.plate
        anchors.verticalCenter: parent.verticalCenter
        source: Qt.resolvedUrl("Workspaces.qml")
        onLoaded: { item.host = root.host; item.bare = true; }
        width: item ? item.implicitWidth : 0; height: item ? item.implicitHeight : 0
    }
    // the Latin part scrambles in the headline face; the kanji part is set in the bundled kanji face
    readonly property string label: root.frame ? root.frame.wsName.toUpperCase() : ""
    readonly property int cut: { const i = label.search(/[\u3000-\u9fff]/); return i < 0 ? label.length : i; }
    Turned {
        id: t; on: root.vertical
        visible: !root.plate
        x: root.lead ? ind.width + 10 : 0
        anchors.verticalCenter: parent.verticalCenter
        Row {
            ScrambleText {
                id: wsLabel
                target: root.label.slice(0, root.cut)
                maxLength: 40
                font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: root.px
                font.variableAxes: ({ "wdth": 125 })
                color: Theme.main
            }
            MText {
                visible: root.cut < root.label.length
                y: wsLabel.text ? wsLabel.baselineOffset - baselineOffset : 0
                raw: root.label.slice(root.cut); maxLength: 20
                font.family: Theme.kanji; font.weight: Font.Black; font.pixelSize: Math.round(root.px * 1.05)
                color: Theme.main
            }
        }
    }
    Connections {
        target: root.frame
        function onWsChanged() { wsLabel.play(); }
        function onPerfTick() { wsLabel.play(); }
    }
}
