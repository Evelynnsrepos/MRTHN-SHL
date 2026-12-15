import QtQuick
import QtQuick.Layouts
import qs.Theme
import qs.Services
import qs.Components

// Messages: the newest notifications, app tag, summary, the body's first line and its age.
// Click one to clear it; CLEAR ALL empties the history.
Tile {
    id: root
    required property date now
    property int rows: 4
    property bool bodies: true
    title: "Messages"
    note: Notifs.dnd ? "Quiet on" : Notifs.history.length ? Notifs.history.length + " held" : "None"

    Repeater {
        model: Notifs.history.slice(0, root.rows)
        Rectangle {
            id: msg
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: lines.implicitHeight + 12
            color: hover.hovered ? Qt.alpha(Theme.main, 0.08) : "transparent"
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Qt.alpha(Theme.main, 0.15) }
            ColumnLayout {
                id: lines
                y: 6; width: parent.width; spacing: 2
                RowLayout {
                    Layout.fillWidth: true; spacing: 10
                    Rectangle {
                        readonly property bool loud: msg.modelData.urgency === 2
                        Layout.preferredWidth: app.implicitWidth + 12; Layout.preferredHeight: 18
                        color: loud ? Theme.alarm : "transparent"; border.color: loud ? Theme.alarm : Theme.main
                        MText { id: app; anchors.centerIn: parent; raw: (msg.modelData.app || "App").toUpperCase(); maxLength: 20; font.family: Theme.micro; font.pixelSize: 10; color: parent.loud ? Theme.bg : Theme.main }
                    }
                    MText { Layout.fillWidth: true; raw: msg.modelData.summary || ""; maxLength: 120; font.weight: Font.Bold }
                    MText { text: root.age(msg.modelData.time); font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.55) }
                }
                MText {
                    visible: root.bodies && !!msg.modelData.body
                    Layout.fillWidth: true
                    raw: (msg.modelData.body || "").split("\n")[0]; maxLength: 160
                    font.pixelSize: 12; color: Qt.alpha(Theme.ink, 0.7)
                }
            }
            HoverHandler { id: hover }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Notifs.remove(msg.modelData.id) }
        }
    }
    MText { visible: Notifs.history.length === 0; text: "Nothing new."; color: Qt.alpha(Theme.ink, 0.5) }
    Row {
        Layout.alignment: Qt.AlignRight
        spacing: 6
        Chip { label: Notifs.dnd ? "QUIET ON" : "QUIET OFF"; selected: Notifs.dnd; onClicked: Notifs.dnd = !Notifs.dnd }
        Chip { visible: Notifs.history.length > 0; label: "CLEAR ALL"; onClicked: Notifs.clearAll() }
    }
    function age(t) {
        const m = Math.max(0, Math.round((root.now.getTime() - t) / 60000));
        return m < 1 ? "NOW" : m < 60 ? m + " MIN" : m < 1440 ? Math.round(m / 60) + " H" : Math.round(m / 1440) + " D";
    }
}
