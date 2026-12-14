import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects
import "../Services/binds.js" as BindsJs
import "../Services/driftwm.js" as DriftJs

// Keybind editor. ↑↓ pick an action, Enter to rebind, then press the new keys. Keys niri already
// uses never reach this screen, so the modifier chips can be toggled and combined with a plain key.
// Delete unbinds, R restores the default, Esc steps back / closes. Every valid change is written
// at once and niri reloads it live.
PanelWindow {
    id: root
    property bool open: false
    property int current: 0
    property bool capturing: false
    property var chips: []                  // modifiers toggled with the chips while capturing
    property string live: ""                // chord shown while capturing
    property string flash: ""               // last status line
    readonly property var actions: Keybinds.actions
    property var canvasKeys: []             // driftwm's own bindings, shown read-only beside the shell's
    signal rowHit()                         // the selected row flashes after a change

    screen: Quickshell.screens.find(s => s.name === Compositor.focusedOutput) || Quickshell.screens[0]
    visible: open || stage.progress > 0 || flood.level > 0
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "mrthn-keybinds"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function toggle() { open = !open; }
    onOpenChanged: {
        capturing = false; chips = []; live = ""; flash = "";
        if (open) {
            collapse.reset(); flood.flood(220); intro.restart(); keys.forceActiveFocus();
            if (Compositor.canvas) Compositor.driftRequest("Bindings", r => root.canvasKeys = DriftJs.bindingRows(r));
        }
        else { if (Keybinds.hasConflicts) Keybinds.revert(); intro.stop(); collapse.run(); flood.drain(160); }
    }
    SequentialAnimation {
        id: intro
        PauseAnimation { duration: Theme.dur(200) }
        ScriptAction { script: { stage.show(320); title.play(); flood.drain(380); } }
    }

    function startCapture() { capturing = true; chips = []; live = ""; capFlash.restart(); }
    function toggleChip(m) {
        const c = chips.slice();
        const i = c.indexOf(m);
        if (i >= 0) c.splice(i, 1); else c.push(m);
        chips = c;
        live = c.join("+");
    }
    function commit(chord) {
        const a = actions[current];
        if (!Keybinds.set(a.id, chord)) { flash = "REFUSED // NEEDS SUPER, CTRL OR ALT (F-KEYS MAY GO ALONE)"; cut.cut(2); return; }
        flash = Keybinds.hasConflicts ? "CONFLICT // NOT SAVED UNTIL RESOLVED" : (chord ? "LINKED // " + chord + " → " + a.label.toUpperCase() : "UNBOUND // " + a.label.toUpperCase());
        capturing = false; chips = []; live = "";
        cut.cut(2);
        root.rowHit();
    }

    Flood { id: flood; anchors.fill: parent; color: Theme.palette.violet; dir: "right" }

    Wipe {
        id: stage
        anchors.fill: parent
        dir: "right"
        progress: 0
        barColor: Theme.palette.yellow

        Rectangle { anchors.fill: parent; color: Qt.alpha(Theme.bg, 0.96) }
        Scanlines { anchors.fill: parent; strength: 0.1 }
        MouseArea { anchors.fill: parent; onClicked: if (!root.capturing) root.open = false }

        // huge sideways word
        Item {
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
            width: title.implicitHeight * 0.8
            clip: true
            ScrambleText {
                id: title
                anchors.centerIn: parent
                rotation: -90
                target: root.capturing ? "LISTEN" : "KEYMAP"
                font.family: Theme.headline; font.weight: Font.Black
                font.pixelSize: Math.min(200, root.height * 0.18)
                font.variableAxes: ({ "wdth": 125 })
                color: root.capturing ? Theme.palette.yellow : Theme.main
            }
        }

        Item {
            id: keys
            anchors.fill: parent
            focus: root.open
            Keys.onPressed: event => {
                event.accepted = true;
                if (root.capturing) {
                    if (event.key === Qt.Key_Escape && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier | Qt.ShiftModifier))) {
                        root.capturing = false; root.chips = []; root.live = ""; return;
                    }
                    const mods = BindsJs.modsFrom(event.modifiers);
                    root.chips.forEach(m => { if (mods.indexOf(m) < 0) mods.push(m); });
                    const k = BindsJs.keyName(event.key, event.text);
                    if (!k) { root.live = mods.join("+"); return; }        // modifiers alone: keep listening
                    root.commit(mods.concat([k]).join("+"));
                    return;
                }
                if (event.key === Qt.Key_Escape) root.open = false;
                else if (event.key === Qt.Key_Down || event.key === Qt.Key_J) root.current = Math.min(root.actions.length - 1, root.current + 1);
                else if (event.key === Qt.Key_Up || event.key === Qt.Key_K) root.current = Math.max(0, root.current - 1);
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.startCapture();
                else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) root.commit("");
                else if (event.key === Qt.Key_R) root.commit(Keybinds.defaultFor(root.actions[root.current].id));
            }
        }

        ColumnLayout {
            x: Math.max(220, root.width * 0.14)
            y: root.height * 0.1
            width: Math.min(root.width - x - 60 - (canvasCol.visible ? canvasCol.width + 50 : 0), 980)
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                Headline { text: "Control map"; font.pixelSize: 30 }
                Item { Layout.fillWidth: true }
                MText {
                    text: Keybinds.hasConflicts ? "CONFLICT // SAVING HELD" : (Keybinds.savedAt ? "LIVE // SAVED " + Keybinds.savedAt : "LIVE")
                    font.family: Theme.micro
                    color: Keybinds.hasConflicts ? Theme.alarm : Theme.main
                }
            }
            MText {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: "ENTER // REBIND   DEL // UNBIND   R // DEFAULT   ESC // CLOSE"
                font.family: Theme.micro
                color: Qt.alpha(Theme.ink, 0.6)
            }
            Item { Layout.preferredHeight: 8 }

            Repeater {
                model: root.actions
                Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool sel: index === root.current
                    readonly property string chord: (sel && root.capturing) ? root.live : (Keybinds.binds[modelData.id] || "")
                    readonly property bool conflict: !!Keybinds.conflicts[modelData.id]
                    Layout.fillWidth: true
                    implicitHeight: sel ? 46 : 32
                    Behavior on implicitHeight { NumberAnimation { duration: Theme.dur(120); easing.type: Easing.OutCubic } }
                    color: sel ? (root.capturing ? Theme.palette.yellow : Theme.ink) : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.dur(120) } }
                    // rows file in when the editor opens
                    opacity: 0
                    transform: Translate { id: shift; x: 60 }
                    Connections {
                        target: root
                        function onOpenChanged() { if (root.open) rowIn.restart(); }
                    }
                    SequentialAnimation {
                        id: rowIn
                        ScriptAction { script: { row.opacity = 0; shift.x = 60; } }
                        PauseAnimation { duration: Theme.dur(260 + row.index * 28) }
                        ParallelAnimation {
                            NumberAnimation { target: shift; property: "x"; to: 0; duration: Theme.dur(240); easing.type: Easing.OutCubic }
                            NumberAnimation { target: row; property: "opacity"; to: 1; duration: Theme.dur(180) }
                        }
                    }

                    Rectangle { visible: !row.sel; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: Qt.alpha(Theme.main, 0.2) }
                    Rectangle { visible: row.conflict; width: 6; height: parent.height; color: Theme.alarm }

                    MText {
                        x: 14; anchors.verticalCenter: parent.verticalCenter
                        text: "K-" + String(row.index + 1).padStart(2, "0")
                        font.family: Theme.micro
                        color: row.sel ? Theme.bg : Theme.main
                    }
                    MText {
                        x: 70; anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.label.toUpperCase()
                        font.family: row.sel ? Theme.headline : Theme.mono
                        font.weight: row.sel ? Font.Black : Font.Normal
                        font.pixelSize: row.sel ? 20 : 13
                        color: row.sel ? Theme.bg : Theme.ink
                    }

                    // the chord as keycaps
                    Row {
                        anchors { right: status.left; rightMargin: 18; verticalCenter: parent.verticalCenter }
                        spacing: 5
                        Repeater {
                            model: row.chord ? row.chord.split("+") : []
                            Rectangle {
                                required property string modelData
                                width: Math.max(28, cap.implicitWidth + 14); height: 24
                                color: row.sel ? Theme.bg : "transparent"
                                border.color: row.conflict ? Theme.alarm : (row.sel ? Theme.bg : Theme.main)
                                MText {
                                    id: cap
                                    anchors.centerIn: parent
                                    raw: modelData === "Mod" ? "SUPER" : modelData.toUpperCase()
                                    maxLength: 16
                                    font.family: Theme.micro
                                    color: row.conflict ? Theme.alarm : (row.sel ? (root.capturing ? Theme.palette.yellow : Theme.ink) : Theme.main)
                                }
                            }
                        }
                        MText {
                            visible: !row.chord
                            text: row.sel && root.capturing ? "PRESS KEYS…" : "—"
                            font.family: Theme.micro
                            color: row.sel ? Theme.bg : Qt.alpha(Theme.ink, 0.4)
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                    MText {
                        id: status
                        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        width: 86
                        horizontalAlignment: Text.AlignRight
                        text: row.conflict ? "CONFLICT" : (Compositor.canvas && row.modelData.id === "overview" ? "NIRI ONLY" : (row.chord ? "BOUND" : "FREE"))
                        font.family: Theme.micro
                        color: row.conflict ? Theme.alarm : (row.sel ? Theme.bg : Qt.alpha(Theme.ink, 0.5))
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { if (root.capturing) return; if (row.sel) root.startCapture(); else root.current = row.index; }
                    }
                    // a cut over the row that just changed
                    Cut { id: rowCut }
                    Connections { target: root; function onRowHit() { if (row.sel) rowCut.cut(3); } }
                }
            }

            Item { Layout.preferredHeight: 10 }

            // capture tools: modifier chips for chords niri would otherwise swallow
            RowLayout {
                visible: root.capturing
                spacing: 6
                MText { text: "ADD //"; font.family: Theme.micro; color: Theme.palette.yellow }
                Repeater {
                    model: ["Mod", "Ctrl", "Alt", "Shift"]
                    Chip {
                        required property string modelData
                        label: modelData === "Mod" ? "SUPER" : modelData.toUpperCase()
                        tone: Theme.palette.yellow
                        selected: root.chips.indexOf(modelData) >= 0
                        onClicked: { root.toggleChip(modelData); keys.forceActiveFocus(); }
                    }
                }
                MText { text: "THEN PRESS A KEY   ESC // CANCEL"; font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.6) }
            }
            ScrambleText {
                id: flashText
                target: root.flash
                maxLength: 80
                font.family: Theme.micro
                color: root.flash.indexOf("CONFLICT") === 0 || root.flash.indexOf("REFUSED") === 0 ? Theme.alarm : Theme.palette.yellow
                onTargetChanged: if (target) play()
            }
        }

        // driftwm session: the compositor's own keys (pan, zoom, bookmarks, windows), read-only
        Column {
            id: canvasCol
            visible: Compositor.canvas && root.canvasKeys.length > 0
            anchors { right: parent.right; rightMargin: 60; top: parent.top; topMargin: root.height * 0.1 }
            width: Math.min(420, root.width * 0.26)
            spacing: 3
            Headline { text: "Canvas"; font.pixelSize: 30 }
            MText { text: "DRIFTWM // ITS OWN KEYS, SET IN THE NIX CONFIG"; font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.6) }
            MText { width: parent.width; wrapMode: Text.Wrap; text: "SUPER+DRAG // PAN   SUPER+SCROLL // ZOOM   ALT+DRAG // MOVE WINDOW   ALT+RIGHT DRAG // RESIZE"; font.family: Theme.micro; color: Theme.main }
            Item { width: 1; height: 10 }
            Repeater {
                model: root.canvasKeys
                Item {
                    required property var modelData
                    width: canvasCol.width; height: 20
                    MText { raw: modelData.action; maxLength: 40; font.family: Theme.micro; color: Theme.ink; width: parent.width * 0.55; elide: Text.ElideRight }
                    MText { anchors.right: parent.right; raw: modelData.keys; maxLength: 40; font.family: Theme.micro; color: Theme.main }
                    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: Qt.alpha(Theme.main, 0.15) }
                }
            }
        }

        // footer: what niri needs to pick these up
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: Math.max(220, root.width * 0.14); rightMargin: 60; bottomMargin: 40 }
            height: foot.implicitHeight + 20
            color: "transparent"
            border.color: Qt.alpha(Theme.main, 0.35)
            Column {
                id: foot
                x: 12; y: 10
                width: parent.width - 24
                spacing: 4
                MText { visible: !Compositor.canvas; text: "NIRI LINK // add this line at the end of your niri config once:"; font.family: Theme.micro; color: Theme.main }
                MText { visible: !Compositor.canvas; width: parent.width; raw: Keybinds.includeLine; maxLength: 300; font.pixelSize: 13; color: Theme.ink; elide: Text.ElideMiddle }
                MText { visible: !Compositor.canvas; width: parent.width; wrapMode: Text.Wrap; text: "Binds here override niri binds with the same keys. Keys niri already uses don't reach this screen; use the chips."; font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.55) }
                MText { visible: Compositor.canvas; text: "DRIFTWM LINK // written into ~/.config/driftwm/config.toml, live"; font.family: Theme.micro; color: Theme.main }
                MText { visible: Compositor.canvas; width: parent.width; wrapMode: Text.Wrap; text: "Binds here override driftwm keys with the same chord. Super+H opens this screen."; font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.55) }
            }
        }
    }
    Collapse { id: collapse; target: stage; onFinished: if (!root.open) { stage.progress = 0; reset(); } }
    SequentialAnimation { id: capFlash; ScriptAction { script: { cut.cut(1); title.play(); } } }
    Cut { id: cut }
    // one or two frames of a pattern flash as it opens, the video's hard-cut punctuation
    Interstitial { id: openFlash; Connections { target: root; function onOpenChanged() { if (root.open) openFlash.flash(); } } }
}
