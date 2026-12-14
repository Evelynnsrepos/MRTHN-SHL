pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "niri.js" as NiriJs
import "driftwm.js" as DriftJs

// One interface for the UI; niri is the primary backend, then driftwm (infinite canvas), Hyprland last.
// Workspace shape: { id, idx, name, output, isFocused, isActive, isUrgent, isOccupied }
Singleton {
    id: root

    readonly property string niriSocket: Quickshell.env("NIRI_SOCKET") || ""
    // driftwm sets XDG_CURRENT_DESKTOP=driftwm; its socket is named after the Wayland display
    readonly property string driftSocket: Quickshell.env("DRIFTWM_SOCKET")
        || ((Quickshell.env("XDG_CURRENT_DESKTOP") || "").split(":").indexOf("driftwm") >= 0
            ? Quickshell.env("XDG_RUNTIME_DIR") + "/driftwm/ipc-" + Quickshell.env("WAYLAND_DISPLAY") + ".sock" : "")
    readonly property string kind: niriSocket ? "niri" : (driftSocket ? "driftwm" : (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ? "hyprland" : "none"))
    readonly property bool canvas: kind === "driftwm"
    readonly property bool connected: kind === "niri" ? eventSocket.connected : (kind === "driftwm" ? driftEvents.connected : kind === "hyprland")

    property var niriState: NiriJs.emptyState()
    // driftwm's state mapped to niriState's shape (driftwm.js), so most of the code below reads either
    property var driftState: DriftJs.emptyState()
    property var driftBookmarks: []
    property var driftRaw: null
    readonly property var wmState: kind === "driftwm" ? driftState : niriState
    // Output name -> refresh rate in Hz. Qt's Screen has no refresh rate under Quickshell, so ask niri.
    property var refreshHz: ({})

    readonly property int windowCount: (kind === "niri" || kind === "driftwm") ? wmState.windows.length : (kind === "hyprland" ? Hyprland.toplevels.values.length : 0)

    readonly property string focusedTitle: {
        if (kind === "niri" || kind === "driftwm") {
            const w = wmState.windows.find(w => w.id === wmState.focusedWindowId);
            return w ? w.title : "";
        }
        if (kind === "hyprland") return Hyprland.activeToplevel ? (Hyprland.activeToplevel.title || "") : "";
        return "";
    }

    // Output that has keyboard focus; OSDs and notification popups appear there.
    readonly property string focusedOutput: {
        if (kind === "niri") {
            const w = niriState.workspaces.find(w => w.isFocused);
            return w ? w.output : "";
        }
        if (kind === "driftwm") {
            const o = driftState.outputs.find(o => o.active);
            return o ? o.name : "";
        }
        if (kind === "hyprland") return Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        return "";
    }

    // niri's own overview (Mod+O): window positions mean nothing while it is open
    readonly property bool overviewOpen: kind === "niri" && niriState.overviewOpen

    // Last-focus ages. niri stamps focus on its monotonic clock; we note when the newest stamp
    // arrived and count from there. `now` ticks every few seconds so ages refresh.
    property real now: Date.now()
    property real newestAt: Date.now()
    readonly property real newestStamp: niriState.windows.reduce((m, w) => Math.max(m, w.focusStamp), 0)
    onNewestStampChanged: newestAt = Date.now()
    Timer { interval: 5000; repeat: true; running: root.kind === "niri"; onTriggered: root.now = Date.now() }
    function focusAge(win) { return NiriJs.focusAge(niriState, win, Math.max(0, now - newestAt) / 1000); }

    // The active workspace on a monitor, and its tiled windows in strip order (niri only).
    function activeWorkspace(output) { return niriState.workspaces.find(w => w.output === output && w.isActive) || null; }
    function stripFor(output) {
        const ws = activeWorkspace(output);
        return kind === "niri" && ws ? NiriJs.stripOf(niriState, ws.id) : [];
    }

    readonly property string keyboardLayout: (kind === "niri" || kind === "driftwm") ? (wmState.keyboardLayouts[wmState.keyboardLayoutIdx] || "") : ""

    // Ends the session (log out).
    function quit() {
        if (kind === "niri") niriRequest({ Action: { Quit: { skip_confirmation: true } } });
        else if (kind === "driftwm") driftRequest({ Action: "quit" });
        else if (kind === "hyprland") Hyprland.dispatch("exit");
    }

    // Idle: screens off (any input wakes them again).
    function powerOffMonitors() {
        if (kind === "niri") niriRequest({ Action: { PowerOffMonitors: {} } });
        else if (kind === "hyprland") Hyprland.dispatch("dpms off");
        // shortcut: driftwm has no screens-off action, so idle only locks there; add one if driftwm gains it
    }
    // every window (launcher's window mode): niri only; titles are untrusted text
    readonly property var allWindows: (kind === "niri" || kind === "driftwm") ? wmState.windows : []

    function nextKeyboardLayout() {
        if (kind === "niri") niriRequest({ Action: { SwitchLayout: { layout: "Next" } } });
        else if (kind === "driftwm") driftRequest({ Action: "switch-layout next" });
    }

    function workspacesFor(output) {
        if (kind === "niri") return NiriJs.workspacesFor(niriState, output);
        if (kind === "driftwm") return driftState.workspaces.filter(w => !output || w.output === output).map(w => Object.assign({ isOccupied: false }, w));
        if (kind === "hyprland") {
            return Hyprland.workspaces.values
                .filter(w => w.id > 0 && (!output || (w.monitor && w.monitor.name === output)))
                .map(w => ({
                    id: w.id, idx: w.id, name: w.name, output: w.monitor ? w.monitor.name : "",
                    isFocused: w.focused, isActive: w.active, isUrgent: w.urgent,
                    isOccupied: w.toplevels.values.length > 0
                }));
        }
        return [];
    }

    // Windows on one workspace (niri; Hyprland lists by workspace id too). Titles are untrusted text.
    function windowsFor(wsId) {
        if (kind === "niri") return niriState.windows.filter(w => w.workspaceId === wsId);
        if (kind === "hyprland") return Hyprland.toplevels.values
            .filter(t => t.workspace && t.workspace.id === wsId)
            .map(t => ({ id: t.address, title: t.title || "", appId: (t.lastIpcObject && t.lastIpcObject.class) || "", isFocused: t.activated }));
        return [];
    }

    function focusWindow(id) {
        if (kind === "niri") niriRequest({ Action: { FocusWindow: { id: id } } });
        else if (kind === "driftwm") driftRequest({ Focus: Number(id) });
        else if (kind === "hyprland") Hyprland.dispatch("focuswindow address:0x" + String(id).replace(/[^0-9a-fA-F]/g, ""));
    }

    function focusWorkspace(ws) {
        if (kind === "niri") niriRequest({ Action: { FocusWorkspace: { reference: { Id: ws.id } } } });
        else if (kind === "driftwm" && driftBookmarks.indexOf(ws.id) >= 0) driftRequest({ Action: "go-to-bookmark " + ws.id });
        else if (kind === "hyprland") Hyprland.dispatch("workspace " + Number(ws.id));
    }

    // niri answers one request per connection, so each action gets a short-lived socket.
    // Payloads are built with JSON.stringify, never by string concatenation.
    function niriRequest(payload, onReply) {
        if (!niriSocket) return;
        const s = requestSocket.createObject(root, { path: niriSocket, payload: JSON.stringify(payload), onReply: onReply || null });
        s.connected = true;
    }
    // driftwm speaks the same line-JSON shape ({"Ok":…} / {"Err":…}), so it reuses the request socket.
    function driftRequest(payload, onReply) {
        if (!driftSocket) return;
        const s = requestSocket.createObject(root, { path: driftSocket, payload: JSON.stringify(payload), onReply: onReply || null });
        s.connected = true;
    }
    function refreshBookmarks() {
        driftRequest({ Bookmark: {} }, r => {
            driftBookmarks = DriftJs.bookmarkNames(r);
            if (driftRaw) driftState = DriftJs.fromState(driftRaw, driftBookmarks);
        });
    }

    Component {
        id: requestSocket
        Socket {
            id: req
            property string payload
            property var onReply
            onConnectedChanged: if (connected) { write(payload + "\n"); flush(); }
            parser: SplitParser {
                onRead: data => {
                    const r = NiriJs.parseLine(data);
                    if (r && r.Err) console.warn("[" + root.kind + "] request failed:", r.Err);
                    else if (req.onReply) req.onReply(r);
                    req.connected = false;
                    req.destroy();
                }
            }
            onError: e => { console.warn("[" + root.kind + "] request socket error", e); req.destroy(); }
        }
    }

    Socket {
        id: eventSocket
        path: root.niriSocket
        connected: root.kind === "niri"
        onConnectedChanged: {
            if (connected) {
                retry.interval = 500;
                root.niriRequest("Outputs", r => root.refreshHz = NiriJs.refreshRates(r));
                write('"EventStream"\n');
                flush();
            } else if (root.kind === "niri") {
                retry.start();
            }
        }
        onError: if (root.kind === "niri") retry.start()
        parser: SplitParser {
            onRead: data => root.niriState = NiriJs.reduce(root.niriState, NiriJs.parseLine(data))
        }
    }

    // driftwm: the subscription pushes the whole state on every change
    Socket {
        id: driftEvents
        path: root.driftSocket
        connected: root.kind === "driftwm"
        onConnectedChanged: {
            if (connected) {
                retry.interval = 500;
                root.refreshBookmarks();
                write('"Subscribe"\n');
                flush();
            } else if (root.kind === "driftwm") {
                retry.start();
            }
        }
        onError: if (root.kind === "driftwm") retry.start()
        parser: SplitParser {
            onRead: data => {
                const st = DriftJs.stateOf(NiriJs.parseLine(data));
                if (!st) return;
                root.driftRaw = st;
                root.driftState = DriftJs.fromState(st, root.driftBookmarks);
                if (DriftJs.bookmarksStale(st, root.driftBookmarks)) root.refreshBookmarks();
            }
        }
    }

    // Reconnect with backoff if the compositor restarts or the socket drops.
    Timer {
        id: retry
        interval: 500
        onTriggered: {
            interval = Math.min(interval * 2, 8000);
            const s = root.kind === "driftwm" ? driftEvents : eventSocket;
            s.connected = false;
            s.connected = true;
        }
    }
}
