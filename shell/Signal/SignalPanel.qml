import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Theme
import qs.Services
import qs.Components
import "../Services/privacy.js" as PrivacyJs

// SIGNAL: privacy mode. Arm or disarm, run the leak probe, and keep the whitelist: the apps that may
// reach the internet while sealed. Opens from the SIGNAL chip or `signal`. Every change asks for your
// password (pkexec); account-tied apps need a two-second hold to allow.
Console {
    id: root
    word: "SIGNAL"
    heading: "SIGNAL // " + (Privacy.armed ? (Privacy.breach ? "HELD // NO VPN" : "SEALED") : "OPEN")
    code: Privacy.allowed.length + " ALLOWED"
    panelWidth: 600
    typing: true
    property string query: ""
    property string warnFor: ""          // the app whose account warning is showing
    onOpened: { Privacy.reloadList(); filter.forceActiveFocus(); }

    // installed apps, one row per whitelist name
    readonly property var apps: {
        const seen = {}, out = [];
        for (const a of DesktopEntries.applications.values) {
            if (a.noDisplay) continue;
            const n = PrivacyJs.appName(a.command);
            if (!n || seen[n]) continue;
            seen[n] = true;
            out.push({ name: n, label: a.name || n, icon: a.icon || "" });
        }
        return out.sort((x, y) => x.label.localeCompare(y.label));
    }
    readonly property var allowedNames: Privacy.allowed.map(a => a.name)
    readonly property var shown: {
        const q = query.trim().toLowerCase();
        return apps.filter(a => allowedNames.indexOf(a.name) < 0 && (!q || a.label.toLowerCase().indexOf(q) >= 0 || a.name.toLowerCase().indexOf(q) >= 0)).slice(0, 60);
    }
    readonly property string typed: query.trim()
    readonly property bool typedNew: PrivacyJs.NAME.test(typed) && allowedNames.indexOf(typed) < 0 && !apps.some(a => a.name === typed)

    // an account-tied app shows its warning first; allowing it then takes the hold
    function ask(name) { if (Privacy.accountNote(name)) warnFor = name; else Privacy.allow(name, false); }

    component Row2: Rectangle {
        property alias text: label.raw
        property alias sub: subLabel.raw
        property color tone: Theme.main
        Layout.fillWidth: true
        implicitHeight: 44
        color: "transparent"
        border.color: Qt.alpha(tone, 0.3)
        MText { id: label; x: 10; y: 6; width: parent.width - 170; maxLength: 60; font.family: Theme.micro; color: Theme.ink }
        MText { id: subLabel; x: 10; y: 24; width: parent.width - 170; maxLength: 80; font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.5) }
    }

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: col
            width: parent.width
            spacing: 6

            // state + actions
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Chip {
                    label: Privacy.busy ? "…" : Privacy.armed ? "DISARM" : "ARM"
                    selected: Privacy.armed
                    tone: Theme.alarm
                    onClicked: Privacy.toggle()
                }
                Chip { label: Privacy.probing ? "PROBING…" : "PROBE"; tone: Theme.accent; onClicked: Privacy.probe() }
                Item { Layout.fillWidth: true }
                MText {
                    raw: !Privacy.installed ? "NOT INSTALLED" : !Privacy.armed ? "OPEN // EVERYTHING ONLINE"
                        : Privacy.breach ? "HELD // CONNECT YOUR VPN" : "SEALED // " + (Privacy.tunnels.join(" ") || "VPN").toUpperCase()
                    font.family: Theme.micro; font.pixelSize: 11
                    color: Privacy.armed ? Theme.alarm : Theme.main
                }
            }
            MText { visible: !!Privacy.error; Layout.fillWidth: true; wrapMode: Text.Wrap; raw: Privacy.error; font.family: Theme.micro; font.pixelSize: 11; color: Theme.alarm }
            Rectangle {
                visible: !!Privacy.probeOut
                Layout.fillWidth: true
                implicitHeight: probeText.implicitHeight + 16
                color: Qt.alpha(Theme.ink, 0.05)
                border.color: Qt.alpha(Theme.accent, 0.4)
                MText { id: probeText; x: 8; y: 8; width: parent.width - 16; wrapMode: Text.Wrap; raw: Privacy.probeOut; maxLength: 2000; elide: Text.ElideNone; font.pixelSize: 11 }
            }

            // the whitelist
            Item { Layout.preferredHeight: 6 }
            MText { text: "ALLOWED WHILE SEALED // " + String(Privacy.allowed.length).padStart(2, "0"); font.family: Theme.micro; color: Theme.accent }
            MText {
                visible: Privacy.allowed.length === 0
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: "NOTHING // ONLY THE VPN, DNS AND THE CLOCK GET THROUGH. ADD APPS BELOW."
                font.family: Theme.micro; font.pixelSize: 11; color: Qt.alpha(Theme.ink, 0.5)
            }
            Repeater {
                model: Privacy.allowed
                Row2 {
                    id: on
                    required property var modelData
                    text: modelData.name.toUpperCase()
                    sub: modelData.account ? "ACCOUNT // " + Privacy.accountNote(modelData.name) : "ALLOWED // ALSO WHAT IT STARTS"
                    tone: modelData.account ? Theme.alarm : Theme.main
                    color: Qt.alpha(Theme.main, 0.1)
                    Rectangle { width: 4; height: parent.height; color: on.tone }
                    Chip { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } label: "REMOVE"; tone: Theme.alarm; onClicked: Privacy.deny(on.modelData.name) }
                }
            }

            // add: installed apps, or a program name typed by hand
            Item { Layout.preferredHeight: 10 }
            MText { text: "ADD AN APP"; font.family: Theme.micro; color: Theme.accent }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 34
                color: "transparent"
                border.color: Qt.alpha(Theme.main, filter.activeFocus ? 0.9 : 0.4)
                MText { x: 10; anchors.verticalCenter: parent.verticalCenter; text: "FIND >"; font.family: Theme.micro; color: Theme.main }
                TextInput {
                    id: filter
                    anchors { left: parent.left; leftMargin: 70; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    color: Theme.ink
                    font.family: Theme.mono; font.pixelSize: 14
                    maximumLength: 64
                    clip: true
                    onTextChanged: { root.query = text; root.warnFor = ""; }
                    Keys.onEscapePressed: root.open = false
                    Keys.onReturnPressed: if (root.typedNew && !Privacy.accountNote(root.typed)) root.ask(root.typed)
                }
            }
            Row2 {
                visible: root.typedNew
                text: "ALLOW \"" + root.typed + "\""
                readonly property string note: Privacy.accountNote(root.typed)
                sub: note ? "ACCOUNT // " + note : "BY PROGRAM FILE NAME, OR A FLATPAK ID LIKE com.spotify.Client"
                tone: note ? Theme.alarm : Theme.main
                Chip { visible: !parent.note; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } label: "ALLOW"; onClicked: root.ask(root.typed) }
            }
            Repeater {
                model: root.shown
                Row2 {
                    id: app
                    required property var modelData
                    readonly property string note: Privacy.accountNote(modelData.name)
                    readonly property bool warning: root.warnFor === modelData.name
                    implicitHeight: warning ? 96 : 44
                    text: modelData.label.toUpperCase()
                    sub: modelData.name + (note ? " // ACCOUNT" : "")
                    tone: note ? Theme.alarm : Theme.main
                    border.color: warning ? Theme.alarm : Qt.alpha(tone, 0.3)
                    Chip {
                        visible: !app.warning
                        anchors { right: parent.right; rightMargin: 8; top: parent.top; topMargin: 8 }
                        label: "ALLOW"; tone: app.tone
                        onClicked: root.ask(app.modelData.name)
                    }
                    // the account warning: say what the account learns, then a two-second hold to allow anyway
                    Rectangle {
                        visible: app.warning
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 4 }
                        height: 50
                        color: Qt.alpha(Theme.alarm, 0.15)
                        MText { x: 8; y: 6; width: parent.width - 170; wrapMode: Text.Wrap; maximumLineCount: 3; raw: "TIED TO AN ACCOUNT // " + app.note; maxLength: 200; font.family: Theme.micro; font.pixelSize: 10; color: Theme.ink }
                        Rectangle {
                            id: hold
                            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                            width: 150; height: 30
                            color: "transparent"; border.color: Theme.alarm
                            Rectangle { width: parent.width * fill.progress; height: parent.height; color: Theme.alarm }
                            MText { anchors.centerIn: parent; text: "HOLD TO ALLOW"; font.family: Theme.micro; font.pixelSize: 11; color: fill.progress > 0.5 ? Theme.palette.void : Theme.alarm }
                            QtObject { id: fill; property real progress: 0 }
                            NumberAnimation { id: grow; target: fill; property: "progress"; to: 1; duration: 2000; onFinished: if (holdArea.pressed) Privacy.allow(app.modelData.name, true) }
                            MouseArea {
                                id: holdArea
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onPressed: { fill.progress = 0; grow.restart(); }
                                onReleased: { grow.stop(); fill.progress = 0; }
                                onCanceled: { grow.stop(); fill.progress = 0; }
                            }
                        }
                    }
                }
            }
            MText {
                visible: root.shown.length === 0 && !root.typedNew
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: "NO MATCH // TYPE THE PROGRAM'S FILE NAME TO ALLOW IT ANYWAY"
                font.family: Theme.micro; font.pixelSize: 11; color: Qt.alpha(Theme.ink, 0.5)
            }
        }
    }
}
