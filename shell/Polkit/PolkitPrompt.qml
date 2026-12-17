import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// Polkit authentication agent, drawn as an ASSERT card over a red flood.
// The typed password lives only in `secret`, is handed to polkit with submit() and cleared at once.
// Esc cancels the request; the program that asked gets "not authorized".
// MRTHN_NO_POLKIT=1 skips registering (the preview sets it, so it never takes your real session's prompts).
Scope {
    id: root
    property string secret: ""
    readonly property var flow: agent.flow
    readonly property bool active: agent.isActive && !!flow

    readonly property var agent: agentLoader.item || ({ isActive: false, flow: null })
    Loader {
        id: agentLoader
        active: !Quickshell.env("MRTHN_NO_POLKIT")
        sourceComponent: PolkitAgent {}
    }

    onActiveChanged: { secret = ""; if (active) head.play(); }

    function submit() {
        if (!flow || !flow.isResponseRequired) return;
        flow.submit(secret);
        secret = "";
    }
    function cancel() { secret = ""; if (flow) flow.cancelAuthenticationRequest(); }

    PanelWindow {
        id: win
        // Shown on the focused screen, then held there while visible (see Compositor.panelScreen).
        property var pinnedScreen: null
        onVisibleChanged: pinnedScreen = visible ? screen : null
        screen: Compositor.panelScreen(pinnedScreen)
        visible: root.active || act.visible
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "mrthn-polkit"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        WarningAct { id: act; shown: root.active; word: "ASSERT"; code: "ELEVATED ACCESS" }

        Item {
            id: keys
            anchors.fill: parent
            focus: root.active
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.submit();
                else if (event.key === Qt.Key_Escape) root.cancel();
                else if (event.key === Qt.Key_Backspace) root.secret = root.secret.slice(0, -1);
                else if (event.text && event.text.charCodeAt(0) >= 32 && root.secret.length < 256) root.secret += event.text;
                event.accepted = true;
            }
        }

        Rectangle {
            id: card
            anchors.centerIn: parent
            opacity: act.level
            scale: 0.96 + 0.04 * act.level
            width: Math.min(parent.width - 80, 640)
            height: col.implicitHeight + 48
            color: Theme.bg
            border.color: Theme.alarm
            border.width: 2
            Rectangle { width: 8; height: parent.height; color: Theme.alarm }

            Column {
                id: col
                x: 32; y: 24
                width: card.width - 56
                spacing: 10

                Row {
                    width: parent.width
                    ScrambleText {
                        id: head
                        target: "ASSERT // ELEVATED ACCESS"
                        font.family: Theme.micro; color: Theme.alarm
                    }
                }
                MText {
                    width: parent.width
                    raw: root.flow ? root.flow.message : ""
                    maxLength: 300
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    font.family: Theme.headline; font.pixelSize: 24; font.weight: Font.Black
                    color: Theme.ink
                }
                MText {
                    width: parent.width
                    raw: root.flow ? "ACTION // " + root.flow.actionId : ""
                    maxLength: 160
                    font.family: Theme.micro
                    color: Qt.alpha(Theme.ink, 0.55)
                }
                Rectangle {
                    width: parent.width; height: 44
                    color: Qt.alpha(Theme.alarm, 0.08)
                    border.color: Theme.alarm
                    MText {
                        x: 12; anchors.verticalCenter: parent.verticalCenter
                        raw: root.flow ? root.flow.inputPrompt : ""
                        maxLength: 40
                        width: 130
                        font.family: Theme.micro; color: Theme.alarm
                    }
                    // what was typed is never drawn: visible responses (rare) show it, passwords show squares
                    MText {
                        visible: !!root.flow && root.flow.responseVisible
                        x: 150; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 162
                        raw: root.secret
                        elide: Text.ElideLeft
                        font.pixelSize: 16
                        color: Theme.ink
                    }
                    Row {
                        visible: !(root.flow && root.flow.responseVisible)
                        x: 150; anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        Repeater { model: Math.min(root.secret.length, 32); Rectangle { width: 10; height: 10; color: Theme.ink } }
                    }
                }
                MText {
                    width: parent.width
                    visible: text !== ""
                    raw: root.flow ? root.flow.supplementaryMessage : ""
                    maxLength: 200
                    wrapMode: Text.Wrap
                    font.family: Theme.micro
                    color: root.flow && root.flow.supplementaryIsError ? Theme.alarm : Theme.main
                }
                MText {
                    text: "ENTER // AUTHORIZE    ESC // DENY"
                    font.family: Theme.micro
                    color: Qt.alpha(Theme.ink, 0.5)
                }
            }
            Scanlines { anchors.fill: parent; strength: 0.06 }
        }
        Cut { id: cut }
        Connections {
            target: root.flow
            ignoreUnknownSignals: true
            function onAuthenticationFailed() { cut.cut(2); }
        }
    }
}
