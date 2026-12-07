.pragma library
// Notification policy, kept pure so tests/run.mjs can cover it.

var HISTORY_MAX = 100;
var BURST_WINDOW_MS = 10000;   // per-app popup rate limit window
var BURST_MAX = 4;             // popups per app per window; the rest go to history only
var DEFAULT_TIMEOUT_MS = 6000;
var MAX_POPUPS = 4;

var LOW = 0, NORMAL = 1, CRITICAL = 2;

// Returns { allow, burst } where burst is the updated { app: [timestamps] } map.
// Critical notifications always pop up, even in do-not-disturb or a flood.
function allowPopup(burst, app, now, dnd, urgency) {
    var next = {};
    Object.keys(burst || {}).forEach(function (k) {
        var recent = burst[k].filter(function (t) { return now - t < BURST_WINDOW_MS; });
        if (recent.length) next[k] = recent;
    });
    var key = app || "?";
    var mine = next[key] || [];
    if (urgency === CRITICAL) {
        next[key] = mine.concat([now]);
        return { allow: true, burst: next };
    }
    if (dnd || mine.length >= BURST_MAX) return { allow: false, burst: next };
    next[key] = mine.concat([now]);
    return { allow: true, burst: next };
}

// Milliseconds before a popup closes itself; 0 = stays until dismissed.
// defaultMs: config "timings.notification", used when the app asks for no particular time.
function timeoutFor(expireTimeoutSec, urgency, defaultMs) {
    if (urgency === CRITICAL) return 0;
    var ms = expireTimeoutSec > 0 ? expireTimeoutSec * 1000 : (defaultMs || DEFAULT_TIMEOUT_MS);
    return Math.max(1000, Math.min(120000, ms));
}

// Newest first; a notification that replaces an older one (same id) takes its place at the top.
function pushHistory(list, entry) {
    var rest = (list || []).filter(function (e) { return e.id !== entry.id; });
    return [entry].concat(rest).slice(0, HISTORY_MAX);
}

function removeHistory(list, id) {
    return (list || []).filter(function (e) { return e.id !== id; });
}

// Only local images: absolute paths, file:// and Qt's image:// provider. Never fetch from the network.
function safeImage(src) {
    var s = src ? String(src) : "";
    if (s.indexOf("image://") === 0 || s.indexOf("file:///") === 0) return s;
    if (s.charAt(0) === "/") return "file://" + s;
    return "";
}
