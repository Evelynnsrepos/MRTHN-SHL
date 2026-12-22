.pragma library
// Read4U's command line, as docs/INTEGRATION.md in its repo describes it: which setup a command uses
// and what `r4u info` and `r4u use` print. Pure, so tests cover it.

var DEVICES = ["auto", "gpu", "cpu"];

// "own": the shell's own voices, settings and daemon. "shared": the person's usual setup, so a
// READ4U_APP the shell inherited is taken out. env(1) also exits 127 when r4u is not installed.
function argv(mode, args) {
    return ["env"].concat(mode === "own" ? ["READ4U_APP=mrthn-shl"] : ["-u", "READ4U_APP"], ["r4u"], args);
}

// `r4u info` -> what the settings page shows, or null (a Read4U too old to have `info`)
function parseInfo(text) {
    var o;
    try { o = JSON.parse(text); } catch (e) { return null; }
    if (!o || typeof o.version !== "string") return null;
    var en = (o.profiles || {}).en || {};
    var voices = (o.voices || []).map(function (v) { return v.label; }).concat(o.builtin || []);
    return { version: o.version, app: o.app || "", device: o.device || "auto", voice: en.live || "", running: o.running === true, voices: voices };
}

// `r4u use` -> the voice after (dir 1) or before (-1) the one marked "* ", or "" when there is none
function nextVoice(text, dir) {
    var all = String(text || "").split("\n").filter(function (l) { return /^[* ] \S/.test(l); });
    if (!all.length) return "";
    var i = all.findIndex(function (l) { return l[0] === "*"; });
    if (i < 0) i = dir > 0 ? -1 : 0;
    return all[(i + dir + all.length) % all.length].slice(2).trim();
}
