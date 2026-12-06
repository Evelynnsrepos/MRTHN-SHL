.pragma library
// Pure state reducer for niri's IPC event stream (niri-ipc `Event` enum, JSON lines).
// Kept free of QML so tests/run.mjs can exercise it under node.

function emptyState() {
    return { workspaces: [], windows: [], focusedWindowId: null, overviewOpen: false, keyboardLayouts: [], keyboardLayoutIdx: 0 };
}

function mapWorkspace(w) {
    return {
        id: w.id, idx: w.idx, name: w.name || "", output: w.output || "",
        isFocused: !!w.is_focused, isActive: !!w.is_active, isUrgent: !!w.is_urgent,
        activeWindowId: w.active_window_id === undefined ? null : w.active_window_id
    };
}

function mapWindow(w) {
    return {
        id: w.id, title: w.title || "", appId: w.app_id || "",
        workspaceId: w.workspace_id === undefined ? null : w.workspace_id,
        isFocused: !!w.is_focused, isFloating: !!w.is_floating, isUrgent: !!w.is_urgent
    };
}

function sortWorkspaces(list) {
    return list.slice().sort(function (a, b) {
        if (a.output !== b.output) return a.output < b.output ? -1 : 1;
        return a.idx - b.idx;
    });
}

// Returns a new state; unknown events return the same state object (newer niri adds events).
function reduce(state, event) {
    if (!event || typeof event !== "object") return state;
    var kind = Object.keys(event)[0];
    var e = event[kind] || {};
    var s = Object.assign({}, state);
    switch (kind) {
    case "WorkspacesChanged":
        s.workspaces = sortWorkspaces((e.workspaces || []).map(mapWorkspace));
        break;
    case "WorkspaceActivated": {
        var target = null;
        s.workspaces.forEach(function (w) { if (w.id === e.id) target = w; });
        if (!target) return state;
        s.workspaces = s.workspaces.map(function (w) {
            var n = Object.assign({}, w);
            if (w.output === target.output) n.isActive = w.id === e.id;
            if (e.focused) n.isFocused = w.id === e.id;
            return n;
        });
        break;
    }
    case "WorkspaceUrgencyChanged":
        s.workspaces = s.workspaces.map(function (w) {
            return w.id === e.id ? Object.assign({}, w, { isUrgent: !!e.urgent }) : w;
        });
        break;
    case "WorkspaceActiveWindowChanged":
        s.workspaces = s.workspaces.map(function (w) {
            return w.id === e.workspace_id ? Object.assign({}, w, { activeWindowId: e.active_window_id === undefined ? null : e.active_window_id }) : w;
        });
        break;
    case "WindowsChanged":
        s.windows = (e.windows || []).map(mapWindow);
        s.focusedWindowId = null;
        s.windows.forEach(function (w) { if (w.isFocused) s.focusedWindowId = w.id; });
        break;
    case "WindowOpenedOrChanged": {
        var win = mapWindow(e.window || {});
        var found = false;
        s.windows = s.windows.map(function (w) {
            if (w.id === win.id) { found = true; return win; }
            return win.isFocused ? Object.assign({}, w, { isFocused: false }) : w;
        });
        if (!found) s.windows = s.windows.concat([win]);
        if (win.isFocused) s.focusedWindowId = win.id;
        else if (s.focusedWindowId === win.id) s.focusedWindowId = null;
        break;
    }
    case "WindowClosed":
        s.windows = s.windows.filter(function (w) { return w.id !== e.id; });
        if (s.focusedWindowId === e.id) s.focusedWindowId = null;
        break;
    case "WindowFocusChanged": {
        var id = e.id === undefined ? null : e.id;
        s.focusedWindowId = id;
        s.windows = s.windows.map(function (w) {
            return w.isFocused === (w.id === id) ? w : Object.assign({}, w, { isFocused: w.id === id });
        });
        break;
    }
    case "WindowUrgencyChanged":
        s.windows = s.windows.map(function (w) {
            return w.id === e.id ? Object.assign({}, w, { isUrgent: !!e.urgent }) : w;
        });
        break;
    case "KeyboardLayoutsChanged":
        s.keyboardLayouts = (e.keyboard_layouts && e.keyboard_layouts.names) || [];
        s.keyboardLayoutIdx = (e.keyboard_layouts && e.keyboard_layouts.current_idx) || 0;
        break;
    case "KeyboardLayoutSwitched":
        s.keyboardLayoutIdx = e.idx || 0;
        break;
    case "OverviewOpenedOrClosed":
        s.overviewOpen = !!e.is_open;
        break;
    default:
        return state;
    }
    return s;
}

// Parses one line from the socket; returns null for blank or malformed lines instead of throwing.
function parseLine(line) {
    if (!line || !line.trim()) return null;
    try { return JSON.parse(line); } catch (err) { return null; }
}

// Workspaces as the bar shows them: per output, plus "occupied" derived from windows.
function workspacesFor(state, output) {
    var occupied = {};
    state.windows.forEach(function (w) { if (w.workspaceId !== null) occupied[w.workspaceId] = true; });
    return state.workspaces
        .filter(function (w) { return !output || w.output === output; })
        .map(function (w) { return Object.assign({}, w, { isOccupied: !!occupied[w.id] }); });
}

// Refresh rate in Hz per output name, from the reply to an "Outputs" request (niri reports mHz).
function refreshRates(reply) {
    var outputs = (reply && reply.Ok && reply.Ok.Outputs) || {};
    var hz = {};
    Object.keys(outputs).forEach(function (name) {
        var o = outputs[name];
        var mode = o.modes && o.current_mode !== null ? o.modes[o.current_mode] : null;
        if (mode) hz[name] = mode.refresh_rate / 1000;
    });
    return hz;
}
