.pragma library
// Read4U's command line, as docs/INTEGRATION.md in its repo describes it: which setup a command uses
// and what `r4u info` and `r4u use` print. Pure, so tests cover it.

var DEVICES = ["auto", "gpu", "cpu"];
var QUALITIES = ["auto", "best", "balanced", "fast"];
var SLEEP = ["off", 15, 30, 45, 60, 90, "end"];
var LANGS = { de: "German", es: "Spanish", fr: "French", it: "Italian", pt: "Portuguese", hi: "Hindi", ja: "Japanese", zh: "Chinese" };

// What the IPC and the binds may run, in r4u's own words. The second list came with reading controls: an
// older r4u would read such a word out loud, so those wait until `info` or the media player shows them.
var USAGE = "sel|clip|look|stop|pause|resume|box|next|back|caption|add sel|add clip|queue next|queue clear|speed +|speed -|speed 0.5-4|sleep off|sleep end|sleep MINUTES";
function command(cmd) {
    var c = String(cmd || "").trim().replace(/\s+/g, " ");
    if (/^(sel|clip|look|stop|pause|resume)$/.test(c)) return { args: [c], isNew: false };
    if (/^(box|next|back|caption|add (sel|clip)|queue (next|clear)|speed ([+-]|[0-9](\.[0-9]{1,2})?)|sleep (off|end|[1-9][0-9]{0,3}))$/.test(c)) return { args: c.split(" "), isNew: true };
    return null;
}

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
    var own = (o.voices || []).map(function (v) { return v.label; });
    // values: what each setting is now. menu: what there is to choose; a setting this Read4U lacks is in neither
    var values = { voice: en.live || "", device: o.device || "auto" }, langs = [];
    if (o.quality !== undefined) values.quality = o.quality;
    if (o.threads !== undefined) values.threads = o.threads;
    if (o.speed !== undefined) values.speed = o.speed;
    if (o.caption !== undefined) values.caption = o.caption === true;
    if (o.more) Object.keys(LANGS).forEach(function (l) {
        var p = (o.profiles || {})[l], m = o.more[l] || {};
        if (!p) return;
        values["voice." + l] = p.live || "";
        langs.push({ lang: l, voices: own.concat(m.voices || []), extra: m.extra || "" });
    });
    return { version: o.version, app: o.app || "", running: o.running === true, values: values,
             menu: { voices: own.concat(o.builtin || []), langs: langs, speeds: o.quality !== undefined, controls: o.speed !== undefined } };
}

// one line of `r4u follow`, or null
function parseFollow(line) {
    var o;
    try { o = JSON.parse(line); } catch (e) { return null; }
    if (!o || typeof o.current !== "string") return null;
    var failed = !o.speaking && o.current.indexOf("error: ") === 0;
    return { speaking: o.speaking === true, paused: o.paused === true, current: o.speaking ? o.current : "", error: failed ? o.current.slice(7) : "",
             sleep: o.sleep === "end" || typeof o.sleep === "number" ? o.sleep : "off", waiting: Array.isArray(o.queue) ? o.queue.length : 0 };
}

// Read4U is a media player while it reads, under a name for each setup
function isPlayer(mode, dbusName) {
    return dbusName === "org.mpris.MediaPlayer2.read4u" + (mode === "own" ? ".app_mrthn_shl" : "");
}

// `r4u use` -> the voice after (dir 1) or before (-1) the one marked "* ", or "" when there is none
function nextVoice(text, dir) {
    var all = String(text || "").split("\n").filter(function (l) { return /^[* ] \S/.test(l); });
    if (!all.length) return "";
    var i = all.findIndex(function (l) { return l[0] === "*"; });
    if (i < 0) i = dir > 0 ? -1 : 0;
    return all[(i + dir + all.length) % all.length].slice(2).trim();
}
