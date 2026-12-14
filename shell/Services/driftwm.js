.pragma library
// driftwm (infinite-canvas compositor) state in the same shape niri.js produces, so the UI needs
// no driftwm branches. driftwm's `Subscribe` stream sends the whole state on every change, so this
// is a mapping, not a reducer. There are no workspaces on a canvas: bookmarks (named canvas spots)
// stand in for them, like driftwm itself exports them over ext-workspace-v1.

function emptyState() {
    return { workspaces: [], windows: [], focusedWindowId: null, overviewOpen: false, keyboardLayouts: [], keyboardLayoutIdx: 0, outputs: [], bookmarks: [] };
}

// bookmarks: names from a `{"Bookmark":{}}` reply, kept by the caller (the state stream lacks them)
function fromState(st, bookmarks) {
    var s = emptyState();
    if (!st || typeof st !== "object") return s;
    s.bookmarks = bookmarks || [];
    s.outputs = (st.outputs || []).map(function (o) {
        return { name: o.name || "", active: !!o.active, activeBookmark: o.active_bookmark || null, camera: o.camera || [0, 0], zoom: o.zoom || 1, size: o.size || [0, 0] };
    });
    s.windows = (st.windows || []).map(function (w) {
        return {
            id: w.id, title: w.title || "", appId: w.app_id || "",
            workspaceId: null,   // a canvas window belongs to no bookmark
            isFocused: !!w.is_focused, isFloating: false, isUrgent: false,
            position: w.position || [0, 0], size: w.size || [0, 0]
        };
    });
    s.windows.forEach(function (w) { if (w.isFocused) s.focusedWindowId = w.id; });
    s.workspaces = [];
    s.outputs.forEach(function (o) {
        s.bookmarks.forEach(function (name, i) {
            s.workspaces.push({
                id: name, idx: i + 1, name: name, output: o.name,
                isFocused: o.active && o.activeBookmark === name, isActive: o.activeBookmark === name,
                isUrgent: false, activeWindowId: null
            });
        });
    });
    var kb = st.layout || st.layout_short;   // nested driftwm reports only the short code
    s.keyboardLayouts = kb ? [kb] : [];
    return s;
}

// Sorted names from a `{"Bookmark":{}}` reply: {"Ok":{"Bookmarks":{"home":[0,0], …}}}
function bookmarkNames(reply) {
    var b = reply && reply.Ok && reply.Ok.Bookmarks;
    return b && typeof b === "object" ? Object.keys(b).sort() : [];
}

// True when a state names a bookmark the list doesn't have (one was added at runtime).
function bookmarksStale(st, bookmarks) {
    var names = [st && st.active_bookmark].concat(((st && st.outputs) || []).map(function (o) { return o.active_bookmark; }));
    return names.some(function (n) { return n && bookmarks.indexOf(n) < 0; });
}

// One event line: {"State":{…}} -> the state payload, or null (the subscribe ack, garbage).
function stateOf(event) {
    return event && typeof event === "object" && event.State && typeof event.State === "object" ? event.State : null;
}

// Minimap: windows and each monitor's view (canvas: centers, Y-up) fitted into a w×h box (Y-down).
// Returns rects in box pixels plus toCanvas(x, y) for clicks. Bounds cover windows and views.
function mapLayout(state, w, h) {
    var rects = [];
    (state.windows || []).forEach(function (win) {
        rects.push({ kind: "window", id: win.id, focused: win.isFocused, cx: win.position[0], cy: win.position[1], w: win.size[0], h: win.size[1] });
    });
    (state.outputs || []).forEach(function (o) {
        var z = o.zoom > 0 ? o.zoom : 1;
        rects.push({ kind: "view", name: o.name, active: o.active, cx: o.camera[0], cy: o.camera[1], w: o.size[0] / z, h: o.size[1] / z });
    });
    if (!rects.length || w <= 0 || h <= 0) return { windows: [], views: [], toCanvas: function () { return [0, 0]; } };
    var x0 = Infinity, x1 = -Infinity, y0 = Infinity, y1 = -Infinity;
    rects.forEach(function (r) {
        x0 = Math.min(x0, r.cx - r.w / 2); x1 = Math.max(x1, r.cx + r.w / 2);
        y0 = Math.min(y0, r.cy - r.h / 2); y1 = Math.max(y1, r.cy + r.h / 2);
    });
    var k = Math.min(w / Math.max(x1 - x0, 1), h / Math.max(y1 - y0, 1));
    var ox = (w - (x1 - x0) * k) / 2, oy = (h - (y1 - y0) * k) / 2;
    function box(r) {
        return Object.assign({}, r, { x: ox + (r.cx - r.w / 2 - x0) * k, y: oy + (y1 - (r.cy + r.h / 2)) * k, w: r.w * k, h: r.h * k });
    }
    var out = rects.map(box);
    return {
        windows: out.filter(function (r) { return r.kind === "window"; }),
        views: out.filter(function (r) { return r.kind === "view"; }),
        toCanvas: function (px, py) { return [Math.round(x0 + (px - ox) / k), Math.round(y1 - (py - oy) / k)]; }
    };
}

// driftwm's own key bindings from a `"Bindings"` reply, for the keymap screen: [{ keys, action }].
// The shell's own binds (spawn …mrthn-shl…) and unbound keys are left out; they have their own rows.
function bindingRows(reply) {
    var keys = (reply && reply.Ok && reply.Ok.Bindings && reply.Ok.Bindings.keys) || [];
    return keys
        .filter(function (b) { return b && typeof b.trigger === "string" && typeof b.action === "string" && b.action !== "none" && b.action.indexOf("mrthn-shl") < 0; })
        .map(function (b) { return { keys: b.trigger.toUpperCase(), action: b.action.replace(/-/g, " ").toUpperCase() }; })
        .sort(function (a, b) { return a.action < b.action ? -1 : a.action > b.action ? 1 : 0; });
}
