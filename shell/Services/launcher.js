.pragma library
.import "emoji.js" as EmojiJs
// Launcher logic, kept pure so tests/run.mjs can cover it: app matching and a calculator
// that parses arithmetic itself (never eval / Function, so typed text can't run code).

var MAX_RESULTS = 8;

// The prompt's first character picks a mode: "=" calculator, ":" emoji, ">" open windows, else apps.
function mode(query, opts) {
    var c = String(query || "").trim().charAt(0);
    if (c === "=") return "calc";
    if (c === ":" && (!opts || opts.emoji)) return "emoji";
    if (c === ">" && (!opts || opts.windows)) return "windows";
    if (c === "+") return "todo";
    return "apps";
}
// emoji matching "party" etc. -> entries shaped like apps, so the same cards show them
function emoji(query, limit) {
    var q = String(query || "").trim().toLowerCase();
    var out = [];
    var L = EmojiJs.LIST;
    for (var i = 0; i < L.length && out.length < 200; i++) {
        var w = L[i][1];
        if (!q || w.indexOf(q) >= 0) out.push({ kind: "emoji", icon: "", char: L[i][0], name: L[i][0] + "  " + w.split(" ")[0], genericName: w.slice(0, 60), rank: w.indexOf(q) === 0 ? 0 : (" " + w).indexOf(" " + q) >= 0 ? 1 : 2 });
    }
    out.sort(function (a, b) { return a.rank - b.rank; });
    return out.slice(0, limit || MAX_RESULTS);
}
// windows: [{ id, title, appId, workspaceId }] -> app-shaped entries, scored like apps
function windows(list, query, limit) {
    var entries = (list || []).map(function (w) {
        return { kind: "window", id: w.id, name: w.title || w.appId || "WINDOW", genericName: w.appId || "", icon: w.appId || "", keywords: [w.appId || ""] };
    });
    return filter(entries, query, limit);
}

// Higher is better; -1 = no match. Name prefix > word prefix > substring > in-order letters.
function score(query, entry) {
    var q = String(query || "").toLowerCase().trim();
    if (!q) return 0;
    var name = String(entry.name || "").toLowerCase();
    var extra = [entry.genericName, entry.comment, (entry.keywords || []).join(" "), entry.id]
        .join(" ").toLowerCase();
    if (name === q) return 1000;
    if (name.indexOf(q) === 0) return 800 - name.length;
    if ((" " + name).indexOf(" " + q) >= 0) return 600 - name.length;
    if (name.indexOf(q) >= 0) return 400 - name.length;
    if (extra.indexOf(q) >= 0) return 200;
    var i = 0;
    for (var c = 0; c < name.length && i < q.length; c++) if (name[c] === q[i]) i++;
    return i === q.length ? 100 - name.length : -1;
}

// entries: [{ name, genericName, comment, keywords, id, ... }] -> best matches first.
function filter(entries, query, limit) {
    var max = limit || MAX_RESULTS;
    var q = String(query || "").trim();
    if (!q) {
        return entries.slice().sort(function (a, b) { return String(a.name).localeCompare(String(b.name)); }).slice(0, max);
    }
    return entries
        .map(function (e) { return { e: e, s: score(q, e) }; })
        .filter(function (x) { return x.s >= 0; })
        .sort(function (a, b) { return b.s - a.s || String(a.e.name).localeCompare(String(b.e.name)); })
        .slice(0, max)
        .map(function (x) { return x.e; });
}

// "=2+3*4" -> "14"; returns null when the text is not a complete expression.
// Grammar: expr = term (('+'|'-') term)*; term = unary (('*'|'/'|'%') unary)*;
// unary = '-' unary | power; power = atom ('^' unary)?; atom = number | '(' expr ')'.
function calc(text) {
    var s = String(text || "").replace(/\s+/g, "").replace(/,/g, ".").replace(/×/g, "*").replace(/÷/g, "/");
    if (!s || s.length > 200) return null;
    var pos = 0;
    function peek() { return s[pos]; }
    function number() {
        var m = /^\d*\.?\d+(e[+-]?\d+)?/i.exec(s.slice(pos));
        if (!m) throw 0;
        pos += m[0].length;
        return parseFloat(m[0]);
    }
    function atom() {
        if (peek() === "(") {
            pos++;
            var v = expr();
            if (peek() !== ")") throw 0;
            pos++;
            return v;
        }
        return number();
    }
    function power() {
        var b = atom();
        if (peek() === "^") { pos++; return Math.pow(b, unary()); }
        return b;
    }
    function unary() {
        if (peek() === "-") { pos++; return -unary(); }
        if (peek() === "+") { pos++; return unary(); }
        return power();
    }
    function term() {
        var v = unary();
        while (peek() === "*" || peek() === "/" || peek() === "%") {
            var op = s[pos++], r = unary();
            v = op === "*" ? v * r : op === "/" ? v / r : v % r;
        }
        return v;
    }
    function expr() {
        var v = term();
        while (peek() === "+" || peek() === "-") {
            var op = s[pos++], r = term();
            v = op === "+" ? v + r : v - r;
        }
        return v;
    }
    try {
        var v = expr();
        if (pos !== s.length || !isFinite(v)) return null;
        return String(Math.round(v * 1e10) / 1e10);
    } catch (e) {
        return null;
    }
}
