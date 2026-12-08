import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// ONI console: a transcript and a command line. Enter sends, Shift+Enter is a new line, Ctrl+L clears,
// Ctrl+. stops, Esc closes. Mod+F1 / `oni`. Replies are plain text (never markup).
Console {
    id: root
    word: "ONI"
    heading: "ONI // " + Oni.cfg.provider.toUpperCase() + " // " + Oni.model.toUpperCase()
    code: Oni.busy ? "RECEIVING ▸▸" : Oni.cfg.enabled ? "LINK READY // 鬼" : "OFFLINE"
    panelWidth: 640
    typing: true
    onOpened: { input.forceActiveFocus(); stamp.restart(); }

    Item {
        anchors.fill: parent

        // the ONI mark: three nested broken rings that spin up while it talks
        Item {
            id: mark
            anchors { right: parent.right; top: parent.top }
            width: 70; height: 70
            Repeater {
                model: 3
                Orbit {
                    required property int index
                    anchors.centerIn: parent
                    width: 70 - index * 20; height: width
                }
            }
            RotationAnimation on rotation { running: Oni.busy; loops: Animation.Infinite; from: 0; to: 360; duration: 1600 }
        }

        Flickable {
            id: scroll
            anchors { left: parent.left; right: parent.right; top: parent.top; bottom: inputBox.top; bottomMargin: 10; rightMargin: 80 }
            contentHeight: log.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            onContentHeightChanged: contentY = Math.max(0, contentHeight - height)
            ColumnLayout {
                id: log
                width: parent.width
                spacing: 10
                MText {
                    visible: Oni.log.length === 0 && !Oni.busy
                    Layout.fillWidth: true; wrapMode: Text.Wrap
                    text: Oni.cfg.enabled
                        ? "ONI ONLINE // ASK ANYTHING. ENTER SENDS, SHIFT+ENTER NEW LINE, CTRL+L CLEARS."
                        : "ONI OFFLINE // TURN IT ON IN SETTINGS (MOD+F3, P-ONI): PICK OLLAMA (LOCAL) OR A KEYED PROVIDER."
                    font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.6)
                }
                Repeater {
                    model: Oni.log.concat(Oni.busy ? [{ role: "assistant", content: Oni.partial + "▌" }] : [])
                    ColumnLayout {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        spacing: 2
                        MText {
                            text: modelData.role === "user" ? "OPERATOR // " + String(index + 1).padStart(3, "0") : modelData.role === "error" ? "FAULT" : "ONI"
                            font.family: Theme.micro; font.pixelSize: 10
                            color: modelData.role === "user" ? Theme.accent : modelData.role === "error" ? Theme.alarm : Theme.main
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: body.implicitHeight + 14
                            color: modelData.role === "user" ? "transparent" : Qt.alpha(modelData.role === "error" ? Theme.alarm : Theme.main, 0.08)
                            border.color: modelData.role === "user" ? Qt.alpha(Theme.accent, 0.4) : "transparent"
                            Rectangle { visible: modelData.role !== "user"; width: 3; height: parent.height; color: modelData.role === "error" ? Theme.alarm : Theme.main }
                            MText {
                                id: body
                                x: 10; y: 7; width: parent.width - 20
                                raw: modelData.content
                                maxLength: 20000
                                wrapMode: Text.Wrap
                                elide: Text.ElideNone
                                font.pixelSize: 13
                                color: Theme.ink
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            id: inputBox
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: Math.min(160, Math.max(44, input.implicitHeight + 22))
            color: Qt.alpha(Theme.main, 0.08)
            border.color: Oni.busy ? Theme.accent : Theme.main
            MText { x: 10; y: 13; text: "ASK://"; font.family: Theme.micro; color: Theme.main }
            TextEdit {
                id: input
                anchors { left: parent.left; leftMargin: 70; right: parent.right; rightMargin: 10; top: parent.top; topMargin: 12 }
                color: Theme.ink
                font.family: Theme.mono; font.pixelSize: 14
                wrapMode: TextEdit.Wrap
                textFormat: TextEdit.PlainText
                selectByMouse: true
                Keys.onPressed: e => {
                    if (e.key === Qt.Key_Escape) { root.open = false; e.accepted = true; }
                    else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && !(e.modifiers & Qt.ShiftModifier)) {
                        if (Oni.ask(text)) { text = ""; stamp.restart(); } else root.flashCut();
                        e.accepted = true;
                    }
                    else if (e.key === Qt.Key_L && (e.modifiers & Qt.ControlModifier)) { Oni.clear(); e.accepted = true; }
                    else if (e.key === Qt.Key_Period && (e.modifiers & Qt.ControlModifier)) { Oni.stop(); e.accepted = true; }
                }
            }
        }
        Row {
            anchors { right: parent.right; bottom: inputBox.top; bottomMargin: 10 }
            spacing: 4
            Chip { visible: Oni.busy; label: "STOP"; tone: Theme.alarm; onClicked: Oni.stop() }
            Chip { visible: !!Oni.lastAnswer; label: "COPY"; onClicked: { Quickshell.execDetached(["wl-copy", "--", Oni.lastAnswer]); root.flashCut(); } }
            Chip { visible: Oni.log.length > 0; label: "CLEAR"; onClicked: Oni.clear() }
        }
    }
    Timer { id: stamp; interval: 1 }
}
