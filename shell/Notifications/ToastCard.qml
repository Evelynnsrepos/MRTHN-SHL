import QtQuick
import qs.Theme
import qs.Components
import "../Services/palette.js" as PaletteJs

// The other pop-up looks (screens.toast): loot (one line, each older one further in), briefing (a
// flat card in the opposite color), stub (a torn ticket). Same fields and signals as NotificationCard.
Item {
    id: root
    property string look: "loot"
    property int index: 0
    property string app: ""
    property string summary: ""
    property string body: ""
    property int urgency: 1
    property var actions: []
    signal activated()
    signal closeRequested()
    readonly property bool loot: look === "loot" || look === "headline"
    readonly property color hue: urgency === 2 ? Theme.alarm : loot ? PaletteJs.appTone(app, Theme.main) : look === "briefing" ? Qt.hsla((Theme.main.hslHue + 0.42) % 1, 0.85, 0.42, 1) : Theme.ink
    readonly property color text: look === "stub" && urgency !== 2 ? Theme.bg : "white"
    implicitWidth: 440
    implicitHeight: loot ? 46 : col.implicitHeight + (look === "stub" ? 40 : 28)

    // loot
    Rectangle {
        visible: root.loot
        x: Math.min(4, root.index) * 22; width: parent.width - x; height: 46
        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0.6; color: Qt.alpha(Theme.bg, 0.96) } GradientStop { position: 1; color: Qt.alpha(Theme.bg, 0.5) } }
        Rectangle { width: 5; height: parent.height; color: root.hue }
        Word { id: who; x: 18; anchors.verticalCenter: parent.verticalCenter; raw: root.app || "Unknown"; maxLength: 14; font.pixelSize: 14; color: root.hue }
        Micro { anchors { left: who.right; leftMargin: 12; right: parent.right; rightMargin: 36; verticalCenter: parent.verticalCenter } raw: root.summary + (root.body ? " · " + root.body : ""); maxLength: 120; font.pixelSize: 13 }
    }
    // briefing
    Rectangle { visible: root.look === "briefing"; anchors.fill: parent; color: root.hue; Rectangle { width: parent.width; height: 4; color: Qt.lighter(root.hue, 1.6) } }
    // stub
    Pen {
        visible: root.look === "stub"; anchors.fill: parent; deps: [root.hue, height]; zoom: 1.5
        pen: g => { g.fillStyle = root.hue; g.beginPath(); g.moveTo(0, 0); g.lineTo(width, 0); g.lineTo(width, height); const n = 22; for (let i = 1; i <= n; i++) g.lineTo(width - i * width / n, i % 2 ? height - 14 : height); g.lineTo(0, 0); g.fill(); }
    }
    MouseArea { anchors.fill: parent; onClicked: root.activated() }
    Column {
        id: col
        visible: !root.loot
        x: 18; y: 14; width: root.width - 36; spacing: 6
        Micro { width: parent.width - 24; raw: root.look === "stub" ? root.app + " · " + Qt.formatTime(new Date(), "HH:mm") : (root.urgency === 2 ? "!! " : "! ") + root.app; maxLength: 60; font.pixelSize: 13; color: root.text }
        Word { width: parent.width; raw: root.summary; maxLength: 120; wrapMode: Text.Wrap; maximumLineCount: 2; font.pixelSize: root.look === "stub" ? 24 : 17; color: root.text }
        MText { visible: root.body !== ""; width: parent.width; raw: root.body; maxLength: 400; wrapMode: Text.Wrap; maximumLineCount: 4; color: root.text }
        Row { visible: root.actions.length > 0; spacing: 8; topPadding: 4; Repeater { model: root.actions.slice(0, 4); Keycap { required property var modelData; text: String(modelData.text).slice(0, 18); ink: root.text; onClicked: modelData.invoke() } } }
    }
    MText {
        anchors { right: parent.right; rightMargin: 12; top: parent.top; topMargin: root.loot ? 15 : 12 }
        text: "✕"; font.pixelSize: 12; color: root.loot ? Theme.ink : root.text
        MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: root.closeRequested() }
    }
}
