pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "niri.js" as NiriJs

// One interface for the UI; niri is the primary backend, Hyprland second.
// Workspace shape: { id, idx, name, output, isFocused, isActive, isUrgent, isOccupied }
Singleton {
    id: root

    readonly property string niriSocket: Quickshell.env("NIRI_SOCKET") || ""
    readonly property string kind: niriSocket ? "niri" : (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ? "hyprland" : "none")
    readonly property bool connected: kind === "niri" ? eventSocket.connected : kind === "hyprland"

    property var niriState: NiriJs.emptyState()
    // Output name -> refresh rate in Hz. Qt's Screen has no refresh rate under Quickshell, so ask niri.
    property var refreshHz: ({})
    // Outputs left to right: [{ name, x, y, width, height }] (niri; logical pixels)
    property var outputs: []
    // the shell's overview is open: rearranging there switches workspaces, keep the HUD quiet
    property bool boardOpen: false
    function refreshOutputs() {
        if (kind === "niri") niriRequest("Outputs", r => { refreshHz = NiriJs.refreshRates(r); outputs = NiriJs.outputLayout(r); });
    }

    readonly property int windowCount: kind === "niri" ? niriState.windows.length : (kind === "hyprland" ? Hyprland.toplevels.values.length : 0)

    readonly property string focusedTitle: {
        if (kind === "niri") {
            const w = niriState.windows.find(w => w.id === niriState.focusedWindowId);
            return w ? w.title : "";
        }
        if (kind === "hyprland") return Hyprland.activeToplevel ? (Hyprland.activeToplevel.title || "") : "";
        return "";
    }

    // Output that has keyboard focus; OSDs and notification popups appear there.
    // Screen for a pop-up window. A shown window keeps its screen (pinned) while that screen exists:
    // moving a shown layer surface to another output recreates it, and doing that while outputs
    // come and go (resume, niri reload) is where Qt Wayland crashed (issue #9).
    function panelScreen(pinned) {
        const all = Quickshell.screens;
        if (pinned && all.includes(pinned)) return pinned;
        return all.find(s => s.name === focusedOutput) || all[0] || null;
    }
    readonly property string focusedOutput: {
        if (kind === "niri") {
            const w = niriState.workspaces.find(w => w.isFocused);
            return w ? w.output : "";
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
    function columnBand(win, top, height) { return kind === "niri" ? NiriJs.columnBand(niriState, win, top, height) : null; }

    // The active workspace on a monitor, and its tiled windows in strip order (niri only).
    function activeWorkspace(output) { return niriState.workspaces.find(w => w.output === output && w.isActive) || null; }
    function stripFor(output) {
        const ws = activeWorkspace(output);
        return kind === "niri" && ws ? NiriJs.stripOf(niriState, ws.id) : [];
    }

    readonly property string keyboardLayout: kind === "niri" ? (niriState.keyboardLayouts[niriState.keyboardLayoutIdx] || "") : ""

    // Ends the session (log out).
    function quit() {
        if (kind === "niri") niriRequest({ Action: { Quit: { skip_confirmation: true } } });
        else if (kind === "hyprland") Hyprland.dispatch("exit");
    }

    // Idle: screens off (any input wakes them again).
    function powerOffMonitors() {
        if (kind === "niri") niriRequest({ Action: { PowerOffMonitors: {} } });
        else if (kind === "hyprland") Hyprland.dispatch("dpms off");
    }
    // every window (launcher's window mode): niri only; titles are untrusted text
    readonly property var allWindows: kind === "niri" ? niriState.windows : []

    function nextKeyboardLayout() {
        if (kind === "niri") niriRequest({ Action: { SwitchLayout: { layout: "Next" } } });
    }

    function workspacesFor(output) {
        if (kind === "niri") return NiriJs.workspacesFor(niriState, output);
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
        else if (kind === "hyprland") Hyprland.dispatch("focuswindow address:0x" + String(id).replace(/[^0-9a-fA-F]/g, ""));
    }

    function focusWorkspace(ws) {
        if (kind === "niri") niriRequest({ Action: { FocusWorkspace: { reference: { Id: ws.id } } } });
        else if (kind === "hyprland") Hyprland.dispatch("workspace " + Number(ws.id));
    }

    // One workspace's windows grouped into niri's columns, floating windows last (niri only).
    function columnsFor(wsId) { return kind === "niri" ? NiriJs.columnsOf(windowsFor(wsId)) : windowsFor(wsId).map(w => ({ col: 0, floating: false, windows: [w] })); }

    // Rearranging (overview). Requests run one after another: each separate socket could
    // otherwise reach niri out of order.
    function niriChain(list, done) {
        if (!list.length) { if (done) done(); return; }
        niriRequest(list[0], () => niriChain(list.slice(1), done));
    }
    function moveWindowToWorkspace(winId, wsId, colIndex) {
        if (kind === "hyprland") { Hyprland.dispatch("movetoworkspacesilent " + Number(wsId) + ",address:0x" + String(winId).replace(/[^0-9a-fA-F]/g, "")); return; }
        const steps = [{ Action: { MoveWindowToWorkspace: { window_id: winId, reference: { Id: wsId }, focus: false } } }];
        if (colIndex > 0) steps.push({ Action: { FocusWindow: { id: winId } } }, { Action: { MoveColumnToIndex: { index: colIndex } } });
        niriChain(steps);
    }
    // moves the window's whole column (niri moves columns, not single tiles)
    function moveColumnToIndex(winId, colIndex) {
        niriChain([{ Action: { FocusWindow: { id: winId } } }, { Action: { MoveColumnToIndex: { index: Math.max(1, colIndex) } } }]);
    }
    function moveWindowToMonitor(winId, output) {
        if (kind === "niri") niriRequest({ Action: { MoveWindowToMonitor: { id: winId, output: output } } });
    }
    function toggleFloating(winId) {
        if (kind === "niri") niriRequest({ Action: { ToggleWindowFloating: { id: winId } } });
    }
    function closeWindow(winId) {
        if (kind === "niri") niriRequest({ Action: { CloseWindow: { id: winId } } });
        else if (kind === "hyprland") Hyprland.dispatch("closewindow address:0x" + String(winId).replace(/[^0-9a-fA-F]/g, ""));
    }

    // niri answers one request per connection, so each action gets a short-lived socket.
    // Payloads are built with JSON.stringify, never by string concatenation.
    function niriRequest(payload, onReply) {
        if (!niriSocket) return;
        const s = requestSocket.createObject(root, { payload: JSON.stringify(payload), onReply: onReply || null });
        s.connected = true;
    }

    Component {
        id: requestSocket
        Socket {
            id: req
            property string payload
            property var onReply
            path: root.niriSocket
            onConnectedChanged: if (connected) { write(payload + "\n"); flush(); }
            parser: SplitParser {
                onRead: data => {
                    const r = NiriJs.parseLine(data);
                    if (r && r.Err) console.warn("[niri] request failed:", r.Err);
                    else if (req.onReply) req.onReply(r);
                    req.connected = false;
                    req.destroy();
                }
            }
            onError: e => { console.warn("[niri] request socket error", e); req.destroy(); }
        }
    }

    Socket {
        id: eventSocket
        path: root.niriSocket
        connected: root.kind === "niri"
        onConnectedChanged: {
            if (connected) {
                retry.interval = 500;
                root.refreshOutputs();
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

    // Reconnect with backoff if niri restarts or the socket drops.
    Timer {
        id: retry
        interval: 500
        onTriggered: {
            interval = Math.min(interval * 2, 8000);
            eventSocket.connected = false;
            eventSocket.connected = true;
        }
    }
}
