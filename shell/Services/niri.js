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

// niri 25.08+ `layout`: column/tile index, tile size, and the tile's spot in the workspace view
// (null when the tile is off screen). niri reports where tiles end up, not where they are mid-animation.
function mapLayout(l) {
    l = l || {};
    var pos = l.pos_in_scrolling_layout, at = l.tile_pos_in_workspace_view, size = l.tile_size;
    return {
        col: pos ? pos[0] : 0, row: pos ? pos[1] : 0,
        w: size ? size[0] : 0, h: size ? size[1] : 0,
        x: at ? at[0] : 0, y: at ? at[1] : 0, onScreen: !!at
    };
}

// Seconds on niri's monotonic clock, or 0.
function stamp(t) { return t ? t.secs + t.nanos / 1e9 : 0; }

function mapWindow(w) {
    return {
        id: w.id, title: w.title || "", appId: w.app_id || "", pid: w.pid || 0,
        workspaceId: w.workspace_id === undefined ? null : w.workspace_id,
        isFocused: !!w.is_focused, isFloating: !!w.is_floating, isUrgent: !!w.is_urgent,
        layout: mapLayout(w.layout), focusStamp: stamp(w.focus_timestamp)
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
    case "WindowLayoutsChanged": {
        var changed = {};
        (e.changes || []).forEach(function (c) { changed[c[0]] = mapLayout(c[1]); });
        s.windows = s.windows.map(function (w) {
            return changed[w.id] ? Object.assign({}, w, { layout: changed[w.id] }) : w;
        });
        break;
    }
    case "WindowFocusTimestampChanged":
        s.windows = s.windows.map(function (w) {
            return w.id === e.id ? Object.assign({}, w, { focusStamp: stamp(e.focus_timestamp) }) : w;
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

// Tiled windows of one workspace in strip order (column, then tile), for the strip map and the targets.
function stripOf(state, wsId) {
    return state.windows
        .filter(function (w) { return w.workspaceId === wsId && !w.isFloating && w.layout.col > 0; })
        .sort(function (a, b) { return a.layout.col - b.layout.col || a.layout.row - b.layout.row; });
}

// Where a tiled window sits in its column when niri gives sizes but no positions (26.04 and older):
// its tiles fill the working area [top, top+height) with equal gaps, so the gap follows from the
// sizes. null for a lone tile or a tabbed column (tiles overlap), where the column is the answer.
function columnBand(state, win, top, height) {
    if (!win || win.isFloating || !win.layout.h) return null;
    var col = stripOf(state, win.workspaceId).filter(function (w) { return w.layout.col === win.layout.col; });
    if (col.length < 2) return null;
    var sum = col.reduce(function (n, w) { return n + w.layout.h; }, 0), gap = (height - sum) / (col.length + 1);
    if (gap < 0) return null;
    var y = top + gap;
    for (var i = 0; i < col.length && col[i].id !== win.id; i++) y += col[i].layout.h + gap;
    return { y: y, h: win.layout.h };
}

// Where niri puts the tiled windows of a workspace, for releases (26.04 and older) that report
// tile sizes but not positions. Columns sit left to right `gap` apart; the view scrolls the way
// niri's default does (center-focused-column "never"): it stays put while the active column is
// fully visible, else moves the shorter way until it is. `view` is the previous scroll (the strip
// x at the working area's left edge), undefined the first time. area: the working area on screen.
// Returns { view, gap, boxes: { windowId: { x, y, w, h } } } or null for an empty strip.
function stripLayout(state, ws, area, view) {
    var tiles = stripOf(state, ws.id);
    if (!tiles.length || area.w <= 0 || area.h <= 0) return null;
    var cols = [];
    tiles.forEach(function (w) {
        var c = cols[cols.length - 1];
        if (c && c.col === w.layout.col) { c.tiles.push(w); c.w = Math.max(c.w, w.layout.w); }
        else cols.push({ col: w.layout.col, w: w.layout.w, tiles: [w] });
    });
    // the gap from a lone full-height tile (area.h - 2 gaps tall), else niri's default 16
    var gap = 16;
    for (var i = 0; i < cols.length; i++) {
        var g = (area.h - cols[i].tiles[0].layout.h) / 2;
        if (cols[i].tiles.length === 1 && g >= 0 && g <= 100) { gap = g; break; }
    }
    var xs = [], x = 0;
    cols.forEach(function (c) { xs.push(x); x += c.w + gap; });
    var active = 0;
    cols.forEach(function (c, k) {
        if (c.tiles.some(function (w) { return ws.activeWindowId !== null && ws.activeWindowId !== undefined ? w.id === ws.activeWindowId : w.isFocused; })) active = k;
    });
    if (typeof view !== "number" || !isFinite(view)) view = xs[0] - gap;
    var cx = xs[active], cw = cols[active].w;
    if (area.w <= cw) view = cx;
    else {
        var pad = Math.min(gap, (area.w - cw) / 2), l = cx - pad, r = cx + cw + pad;
        if (!(view <= l && r <= view + area.w)) view = Math.abs(view - l) <= Math.abs(view + area.w - r) ? l : r - area.w;
    }
    var boxes = {};
    cols.forEach(function (c, k) {
        c.tiles.forEach(function (w) {
            var band = c.tiles.length > 1 ? columnBand(state, w, area.y, area.h) : null;
            boxes[w.id] = { x: area.x + xs[k] - view, y: band ? band.y : area.y + gap, w: w.layout.w, h: band ? band.h : w.layout.h };
        });
    });
    return { view: view, gap: gap, boxes: boxes };
}

// Seconds since a window was last focused: the newest stamp counts as `newestAgo` seconds ago
// (niri's clock is monotonic and QML has none, so ages are relative to the most recent focus).
function focusAge(state, win, newestAgo) {
    var newest = 0;
    state.windows.forEach(function (w) { if (w.focusStamp > newest) newest = w.focusStamp; });
    if (win.isFocused) return 0;
    if (!win.focusStamp) return -1;
    return Math.max(0, newest - win.focusStamp + (newestAgo || 0));
}

// "now", "42s", "12m", "3h" for the strip map.
function ageText(sec) {
    if (sec < 0) return "";
    if (sec < 5) return "now";
    if (sec < 60) return Math.floor(sec) + "s";
    if (sec < 3600) return Math.floor(sec / 60) + "m";
    return Math.floor(sec / 3600) + "h";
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

// Output names left to right (then top to bottom) by logical position, with their logical size.
function outputLayout(reply) {
    var outputs = (reply && reply.Ok && reply.Ok.Outputs) || {};
    return Object.keys(outputs).filter(function (n) { return outputs[n].logical; }).map(function (n) {
        var l = outputs[n].logical;
        return { name: n, x: l.x, y: l.y, width: l.width, height: l.height };
    }).sort(function (a, b) { return a.x - b.x || a.y - b.y; });
}

// One workspace's windows as columns in niri's order: [{ col, floating, windows }], floating last.
function columnsOf(windows) {
    var cols = {}, floating = [];
    windows.forEach(function (w) {
        if (!w.layout.col) { floating.push(w); return; }
        (cols[w.layout.col] = cols[w.layout.col] || []).push(w);
    });
    var out = Object.keys(cols).map(Number).sort(function (a, b) { return a - b; }).map(function (c) {
        return { col: c, floating: false, windows: cols[c].sort(function (a, b) { return a.layout.row - b.layout.row; }) };
    });
    floating.forEach(function (w) { out.push({ col: 0, floating: true, windows: [w] }); });
    return out;
}

// Windows most recently focused first (the alt-tab order): the focused one leads, then by niri's
// focus timestamp; windows never focused keep their id order at the end.
function mru(windows) {
    return (windows || []).slice().sort(function (a, b) {
        return (!!b.isFocused - !!a.isFocused) || (b.focusStamp - a.focusStamp) || (a.id - b.id);
    });
}

// rect minus each hole: the pieces left over (up to four per hole), as {x, y, w, h}
function cut(rect, holes) {
    var out = [rect];
    holes.forEach(function (h) {
        var next = [];
        out.forEach(function (r) {
            var x0 = Math.max(r.x, h.x), y0 = Math.max(r.y, h.y), x1 = Math.min(r.x + r.w, h.x + h.w), y1 = Math.min(r.y + r.h, h.y + h.h);
            if (x0 >= x1 || y0 >= y1) { next.push(r); return; }
            if (r.y < y0) next.push({ x: r.x, y: r.y, w: r.w, h: y0 - r.y });                       // above
            if (y1 < r.y + r.h) next.push({ x: r.x, y: y1, w: r.w, h: r.y + r.h - y1 });            // below
            if (r.x < x0) next.push({ x: r.x, y: y0, w: x0 - r.x, h: y1 - y0 });                    // left
            if (x1 < r.x + r.w) next.push({ x: x1, y: y0, w: r.x + r.w - x1, h: y1 - y0 });         // right
        });
        out = next;
    });
    return out;
}
// Where the halftone veil goes: over the unfocused windows, but never over a window stacked above
// them. Floating windows sit above tiled ones, and the focused floating one above other floating
// ones, so a dialog over its parent stays readable. wins: on-screen windows with layout x/y/w/h.
function veilRects(wins) {
    var box = function (w) { return { x: w.layout.x, y: w.layout.y, w: w.layout.w, h: w.layout.h }; };
    var floating = wins.filter(function (w) { return w.isFloating; });
    var focused = wins.filter(function (w) { return w.isFocused; })[0];
    var out = [];
    wins.forEach(function (w) {
        if (w.isFocused) return;
        var above = w.isFloating ? (focused && focused.isFloating ? [focused] : []) : floating.concat(focused ? [focused] : []);
        out = out.concat(cut(box(w), above.map(box)));
    });
    return out;
}
