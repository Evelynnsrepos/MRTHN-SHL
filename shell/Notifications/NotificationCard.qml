import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Theme
import qs.Components

// "INCOMING TRANSMISSION" card. Pure presentation: fields come in already cleaned
// (Notifs.entryFor), and everything is drawn as plain text.
Rectangle {
    id: root
    property string app: ""
    property string summary: ""
    property string body: ""
    property int urgency: 1
    property real time: 0
    property string image: ""
    property string icon: ""
    property var actions: []        // [{ text, invoke }]
    property bool showTime: false
    readonly property bool critical: urgency === 2
    readonly property color tone: critical ? Theme.alarm : Theme.main

    signal activated()
    signal closeRequested()

    implicitWidth: 400
    implicitHeight: col.implicitHeight + 20
    color: tone

    Rectangle {
        id: inner
        anchors { fill: parent; leftMargin: 4; topMargin: 4; rightMargin: 4; bottomMargin: 4 }
        color: "#050507"

        MouseArea { anchors.fill: parent; onClicked: root.activated() }

        ColumnLayout {
            id: col
            x: 12; y: 8
            width: inner.width - 24
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                MText {
                    text: (root.critical ? "PRIORITY // " : "INCOMING // ") + (root.app || "UNKNOWN").toUpperCase()
                    font.family: Theme.micro; font.pixelSize: 10
                    color: root.tone
                    Layout.fillWidth: true
                }
                MText {
                    visible: root.showTime
                    text: Qt.formatDateTime(new Date(root.time), "hh:mm")
                    font.family: Theme.micro; font.pixelSize: 10
                    color: Qt.alpha("#F2F2EE", 0.5)
                }
                MText {
                    text: "✕"
                    font.pixelSize: 12
                    color: "#F2F2EE"
                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: root.closeRequested() }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Item {
                    visible: root.image !== "" || root.icon !== ""
                    implicitWidth: 40; implicitHeight: 40
                    Layout.alignment: Qt.AlignTop
                    Image {
                        anchors.fill: parent
                        visible: root.image !== ""
                        source: root.image
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize: Qt.size(80, 80)
                    }
                    IconImage {
                        anchors.fill: parent
                        visible: root.image === ""
                        source: root.icon
                        asynchronous: true
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Headline {
                        text: root.summary
                        font.pixelSize: 17
                        color: "#F2F2EE"
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                        visible: text.length > 0
                    }
                    MText {
                        text: root.body
                        color: Qt.alpha("#F2F2EE", 0.85)
                        wrapMode: Text.Wrap
                        maximumLineCount: 4
                        Layout.fillWidth: true
                        visible: text.length > 0
                    }
                }
            }

            Flow {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 6
                visible: root.actions.length > 0
                Repeater {
                    model: root.actions
                    Chip {
                        required property var modelData
                        label: String(modelData.text).toUpperCase().slice(0, 24)
                        tone: root.tone
                        onClicked: modelData.invoke()
                    }
                }
            }
        }
    }
}
