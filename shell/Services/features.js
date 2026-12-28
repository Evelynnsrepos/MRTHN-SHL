.pragma library
// Settings for the system features (idle, display, game mode, audio, Bluetooth, capture, weather, ONI,
// launcher modes, Read4U, notifications). One schema drives validation, defaults and the settings screen rows,
// so a new option is one line here. Like config.js: the file is user data, never code.

// kinds: bool | int {min,max,step} | choice {choices} | time ("HH:MM") | text {max}
var SCHEMA = {
    // edits to the drawn picture; the file itself is never touched (shaders/grade.frag)
    wallpaper: {
        brightness:     { kind: "int", def: 0, min: -100, max: 100, step: 5, label: "Dim or brighten" },
        contrast:       { kind: "int", def: 0, min: -100, max: 100, step: 5, label: "Contrast" },
        color:          { kind: "choice", def: "none", choices: ["none", "grey", "sepia", "shell", "duo", "negative"], label: "Color look" },
        strength:       { kind: "int", def: 100, min: 0, max: 100, step: 5, label: "Look strength" },
        saturation:     { kind: "int", def: 0, min: -100, max: 100, step: 5, label: "Saturation" },
        warmth:         { kind: "int", def: 0, min: -100, max: 100, step: 5, label: "Warmth" },
        hue:            { kind: "int", def: 0, min: -180, max: 180, step: 5, label: "Hue" }
    },
    idle: {
        enabled:        { kind: "bool", def: true, label: "Idle actions" },
        lockAfter:      { kind: "int", def: 10, min: 0, max: 240, step: 1, label: "Lock after (min, 0 = never)" },
        screensOffAfter:{ kind: "int", def: 15, min: 0, max: 240, step: 1, label: "Screens off after (min)" },
        suspendAfter:   { kind: "int", def: 0, min: 0, max: 480, step: 5, label: "Suspend after (min)" },
        lockBeforeSleep:{ kind: "bool", def: true, label: "Lock before any sleep" },
        awakeMedia:     { kind: "bool", def: true, label: "Stay awake while media plays" },
        awakeFullscreen:{ kind: "bool", def: true, label: "Stay awake in fullscreen" }
    },
    nightLight: {
        mode:           { kind: "choice", def: "off", choices: ["off", "on", "schedule"], label: "Night light" },
        temperature:    { kind: "int", def: 4000, min: 1500, max: 6000, step: 100, label: "Warmth (K)" },
        from:           { kind: "time", def: "21:00", label: "Night from" },
        to:             { kind: "time", def: "07:00", label: "Night until" }
    },
    brightness: {
        ddc:            { kind: "bool", def: false, label: "Monitor brightness (DDC)" },
        step:           { kind: "int", def: 10, min: 1, max: 50, step: 1, label: "Brightness step (%)" }
    },
    gameMode: {
        quietFullscreen:{ kind: "bool", def: true, label: "Hold popups in fullscreen" },
        allowCritical:  { kind: "bool", def: true, label: "Critical still breaks through" }
    },
    audio: {
        maxVolume:      { kind: "int", def: 100, min: 100, max: 150, step: 5, label: "Max volume (%)" },
        showApps:       { kind: "bool", def: true, label: "Per-app mixer" }
    },
    media: {
        oneAtATime:     { kind: "bool", def: true, label: "One source at a time" },
        spotifyQueue:   { kind: "bool", def: false, label: "Spotify's queue" }
    },
    bluetooth: {
        scanSeconds:    { kind: "int", def: 30, min: 5, max: 300, step: 5, label: "Scan time (s)" },
        showUnnamed:    { kind: "bool", def: false, label: "Show unnamed devices" }
    },
    record: {
        dir:            { kind: "text", def: "~/Videos/MRTHN", max: 400, label: "Clip folder" },
        fps:            { kind: "int", def: 60, min: 10, max: 240, step: 5, label: "Frame rate" },
        audio:          { kind: "choice", def: "system", choices: ["none", "system", "system+mic"], label: "Audio" },
        quality:        { kind: "choice", def: "high", choices: ["medium", "high", "very_high", "ultra"], label: "Quality" },
        replay:         { kind: "bool", def: false, label: "Instant replay buffer" },
        replaySeconds:  { kind: "int", def: 30, min: 5, max: 600, step: 5, label: "Replay length (s)" },
        cursor:         { kind: "bool", def: true, label: "Show cursor" }
    },
    weather: {
        enabled:        { kind: "bool", def: false, label: "Weather (open-meteo.com)" },
        place:          { kind: "text", def: "", max: 80, label: "Place" },
        units:          { kind: "choice", def: "metric", choices: ["metric", "imperial"], label: "Units" },
        refreshMin:     { kind: "int", def: 30, min: 10, max: 240, step: 5, label: "Refresh (min)" }
    },
    oni: {
        enabled:        { kind: "bool", def: false, label: "ONI" },
        provider:       { kind: "choice", def: "ollama", choices: ["ollama", "anthropic", "openai"], label: "Provider" },
        model:          { kind: "text", def: "", max: 120, label: "Model" },
        endpoint:       { kind: "text", def: "", max: 300, label: "Endpoint" },
        keyFile:        { kind: "text", def: "~/.config/mrthn-shl/oni.key", max: 400, label: "API key file" },
        voice:          { kind: "choice", def: "terse", choices: ["terse", "plain", "verbose"], label: "Voice" }
    },
    launcher: {
        // flood is the original full-screen one; the others leave the desktop in view
        style:          { kind: "choice", def: "docket", choices: ["docket", "reticle", "ticket", "band", "flood"], label: "Look" },
        emoji:          { kind: "bool", def: true, label: "Emoji mode ( : )" },
        windows:        { kind: "bool", def: true, label: "Windows mode ( > )" }
    },
    dashboard: {
        style:          { kind: "choice", def: "hub", choices: ["hub", "trajectory", "flood"], label: "Dashboard",
                          legacy: { board: "hub", column: "trajectory" } }
    },
    settingsPanel: {
        // side and full are the old names; full hid the desktop, so it opens beside it now
        mode:           { kind: "choice", def: "right", choices: ["right", "left", "wide"], label: "Settings window",
                          legacy: { side: "right", full: "right" } }
    },
    read4u: {
        mode:           { kind: "choice", def: "shared", choices: ["shared", "own"], label: "Voices and settings" }
    },
    notifs: {
        group:          { kind: "bool", def: true, label: "Group history by app" }
    }
};
var SECTIONS = Object.keys(SCHEMA);
var TIME_RE = /^([01][0-9]|2[0-3]):[0-5][0-9]$/;

function defaultsFor(sec) {
    var o = {}, s = SCHEMA[sec];
    for (var k in s) o[k] = s[k].def;
    return o;
}
function defaults() {
    var o = {};
    SECTIONS.forEach(function (sec) { o[sec] = defaultsFor(sec); });
    return o;
}
// is any wallpaper edit on? (strength alone changes nothing)
function wallpaperEdited(w) {
    return ["brightness", "contrast", "saturation", "warmth", "hue"].some(function (k) { return w[k] !== 0; }) || (w.color !== "none" && w.strength > 0);
}
function validValue(f, v) {
    if (f.kind === "bool") return typeof v === "boolean";
    if (f.kind === "int") return typeof v === "number" && isFinite(v) && Math.round(v) === v && v >= f.min && v <= f.max;
    if (f.kind === "choice") return f.choices.indexOf(v) >= 0;
    if (f.kind === "time") return typeof v === "string" && TIME_RE.test(v);
    if (f.kind === "text") return typeof v === "string" && v.length <= (f.max || 200) && !/[\0\n\r]/.test(v);
    return false;
}
// raw: the whole config object. Writes valid sections onto c, warns about the rest.
function validateInto(c, raw, warn) {
    SECTIONS.forEach(function (sec) {
        c[sec] = defaultsFor(sec);
        var r = raw[sec];
        if (r === undefined) return;
        if (!r || typeof r !== "object" || Array.isArray(r)) { warn(sec + " must be an object, using defaults"); return; }
        for (var k in r) {
            var f = SCHEMA[sec][k];
            if (!f) { warn("unknown setting " + sec + "." + String(k).slice(0, 32)); continue; }
            var v = f.legacy && f.legacy.hasOwnProperty(r[k]) ? f.legacy[r[k]] : r[k];     // an old name of a choice
            if (validValue(f, v)) c[sec][k] = f.kind === "text" ? v.trim() : v;
            else warn(sec + "." + k + " has a bad value, using " + JSON.stringify(f.def));
        }
    });
}

function home(p, homeDir) { return typeof p === "string" && p.indexOf("~/") === 0 ? homeDir + p.slice(1) : p; }
function minutes(t) { var m = TIME_RE.exec(t); return m ? Number(m[1]) * 60 + Number(t.slice(3)) : 0; }

// ── night light: argv for wlsunset (wlr-gamma-control, which niri supports) ──
// "on" = night all day except one minute; "schedule" = warm between from and to.
function nightArgs(n) {
    if (!n || n.mode === "off") return null;
    var low = String(n.temperature), high = String(Math.max(n.temperature + 1, 6500));
    if (n.mode === "on") return ["wlsunset", "-t", low, "-T", high, "-S", "23:59", "-s", "00:00", "-d", "1"];
    return ["wlsunset", "-t", low, "-T", high, "-S", n.to, "-s", n.from, "-d", "900"];
}

// ── brightness: `ddcutil detect --terse` -> { "DP-2": 5, ... } (connector -> i2c bus) ──
function parseDdcDetect(text) {
    var out = {}, bus = -1;
    String(text || "").split("\n").forEach(function (l) {
        var b = /I2C bus:\s*\/dev\/i2c-(\d+)/.exec(l);
        if (b) { bus = Number(b[1]); return; }
        var c = /DRM[_ ]connector:\s*card\d+-(\S+)/.exec(l);
        if (c && bus >= 0) { out[c[1]] = bus; bus = -1; }
        if (/^\s*$/.test(l)) bus = -1;
    });
    return out;
}
// `ddcutil getvcp 10 --brief` -> "VCP 10 C 50 100" -> { value: 50, max: 100 }
function parseVcp(text) {
    var m = /VCP\s+10\s+C\s+(\d+)\s+(\d+)/.exec(String(text || ""));
    return m ? { value: Number(m[1]), max: Number(m[2]) } : null;
}

// ── capture: gpu-screen-recorder argv ──
function recordArgs(r, output, file, replayDir) {
    var a = ["gpu-screen-recorder", "-w", output, "-f", String(r.fps), "-q", r.quality, "-c", "mp4",
             "-cursor", r.cursor ? "yes" : "no"];
    if (r.audio === "system") a.push("-a", "default_output");
    else if (r.audio === "system+mic") a.push("-a", "default_output|default_input");
    if (replayDir) a.push("-r", String(r.replaySeconds), "-o", replayDir);
    else a.push("-o", file);
    return a;
}
function stamp(d) {
    function p(n) { return String(n).padStart(2, "0"); }
    return d.getFullYear() + "-" + p(d.getMonth() + 1) + "-" + p(d.getDate()) + "_" + p(d.getHours()) + "-" + p(d.getMinutes()) + "-" + p(d.getSeconds());
}

// ── weather: open-meteo (no key). Codes -> short words in the shell's voice. ──
function weatherWord(code) {
    if (code === 0) return "CLEAR";
    if (code <= 2) return "BROKEN CLOUD";
    if (code === 3) return "OVERCAST";
    if (code <= 48) return "FOG";
    if (code <= 57) return "DRIZZLE";
    if (code <= 67) return "RAIN";
    if (code <= 77) return "SNOW";
    if (code <= 82) return "SHOWERS";
    if (code <= 86) return "SNOW SHOWERS";
    return "STORM";
}
function weatherUrl(lat, lon, units) {
    var u = "https://api.open-meteo.com/v1/forecast?latitude=" + Number(lat).toFixed(3) + "&longitude=" + Number(lon).toFixed(3)
        + "&current=temperature_2m,apparent_temperature,weather_code,wind_speed_10m,relative_humidity_2m"
        + "&daily=temperature_2m_max,temperature_2m_min,weather_code&forecast_days=4&timezone=auto";
    if (units === "imperial") u += "&temperature_unit=fahrenheit&wind_speed_unit=mph";
    return u;
}
function geocodeUrl(place) {
    return "https://geocoding-api.open-meteo.com/v1/search?count=1&format=json&name=" + encodeURIComponent(place);
}
function parseWeather(text) {
    var j;
    try { j = JSON.parse(text); } catch (e) { return null; }
    if (!j || !j.current) return null;
    var c = j.current, d = j.daily || {};
    var days = (d.time || []).map(function (t, i) {
        return { date: t, max: Math.round(d.temperature_2m_max[i]), min: Math.round(d.temperature_2m_min[i]), word: weatherWord(d.weather_code[i]) };
    });
    return { temp: Math.round(c.temperature_2m), feels: Math.round(c.apparent_temperature), word: weatherWord(c.weather_code),
             code: c.weather_code, wind: Math.round(c.wind_speed_10m), humidity: Math.round(c.relative_humidity_2m), days: days };
}
function parseGeocode(text) {
    var j;
    try { j = JSON.parse(text); } catch (e) { return null; }
    var r = j && j.results && j.results[0];
    return r ? { lat: r.latitude, lon: r.longitude, name: String(r.name || "").slice(0, 60) } : null;
}

// ── ONI: request + streamed reply, per provider. The key never goes into argv: curl reads it from stdin (-K -). ──
var ONI_VOICES = {
    terse: "You are ONI, the onboard assistant of a desktop shell. Answer briefly and precisely. Plain text, no markdown headings.",
    plain: "You are ONI, the onboard assistant of a desktop shell. Answer clearly. Plain text.",
    verbose: "You are ONI, the onboard assistant of a desktop shell. Answer thoroughly with reasoning. Plain text."
};
function oniDefaults(provider) {
    return {
        ollama: { endpoint: "http://127.0.0.1:11434", model: "llama3.2" },
        anthropic: { endpoint: "https://api.anthropic.com", model: "claude-sonnet-5-5" },
        openai: { endpoint: "https://api.openai.com", model: "gpt-4o-mini" }
    }[provider];
}
// messages: [{ role: "user"|"assistant", content }]. Returns { url, body, headers (no key) }.
function oniRequest(o, messages) {
    var d = oniDefaults(o.provider);
    var base = (o.endpoint || d.endpoint).replace(/\/+$/, "");
    var model = o.model || d.model;
    var sys = ONI_VOICES[o.voice] || ONI_VOICES.terse;
    if (o.provider === "anthropic")
        return { url: base + "/v1/messages", headers: ["content-type: application/json", "anthropic-version: 2023-06-01"],
                 body: JSON.stringify({ model: model, max_tokens: 2048, stream: true, system: sys, messages: messages }) };
    if (o.provider === "openai")
        return { url: base + "/v1/chat/completions", headers: ["content-type: application/json"],
                 body: JSON.stringify({ model: model, stream: true, messages: [{ role: "system", content: sys }].concat(messages) }) };
    return { url: base + "/api/chat", headers: ["content-type: application/json"],
             body: JSON.stringify({ model: model, stream: true, messages: [{ role: "system", content: sys }].concat(messages) }) };
}
// curl config text (stdin). Values are quoted for curl's config syntax.
function curlQuote(s) { return "\"" + String(s).replace(/\\/g, "\\\\").replace(/"/g, "\\\"").replace(/\n/g, "\\n") + "\""; }
function oniCurlConfig(o, req, key) {
    var lines = ["url = " + curlQuote(req.url), "silent", "show-error", "no-buffer", "max-time = 300"];
    req.headers.forEach(function (h) { lines.push("header = " + curlQuote(h)); });
    if (key && o.provider === "anthropic") lines.push("header = " + curlQuote("x-api-key: " + key));
    else if (key) lines.push("header = " + curlQuote("Authorization: Bearer " + key));
    lines.push("data-binary = " + curlQuote(req.body));
    return lines.join("\n") + "\n";
}
// One line of the stream -> { text, done, error } (any may be missing).
function oniChunk(provider, line) {
    line = String(line || "").trim();
    if (!line) return {};
    if (provider !== "ollama") {
        if (line.indexOf("data:") !== 0) return line.charAt(0) === "{" ? oniError(line) : {};
        line = line.slice(5).trim();
        if (line === "[DONE]") return { done: true };
    }
    var j;
    try { j = JSON.parse(line); } catch (e) { return {}; }
    if (j.error) return { error: String(j.error.message || j.error).slice(0, 300) };
    if (provider === "anthropic") {
        if (j.type === "content_block_delta" && j.delta && j.delta.text) return { text: j.delta.text };
        if (j.type === "message_stop") return { done: true };
        return {};
    }
    if (provider === "openai") {
        var c = j.choices && j.choices[0];
        return c && c.delta && c.delta.content ? { text: c.delta.content } : (c && c.finish_reason ? { done: true } : {});
    }
    return { text: (j.message && j.message.content) || "", done: !!j.done };
}
function oniError(line) {
    try { var j = JSON.parse(line); if (j.error) return { error: String(j.error.message || j.error).slice(0, 300) }; } catch (e) {}
    return {};
}

// ── notifications: history grouped by app, newest group first ──
function groupHistory(history) {
    var groups = [], byApp = {};
    (history || []).forEach(function (n) {
        var k = n.app || "SYSTEM";
        if (!byApp[k]) { byApp[k] = { app: k, items: [] }; groups.push(byApp[k]); }
        byApp[k].items.push(n);
    });
    return groups;
}

// ── idle: which stage applies after `idleMin` minutes ──
function idleStages(i) {
    var s = [];
    if (!i || !i.enabled) return s;
    if (i.lockAfter > 0) s.push({ action: "lock", after: i.lockAfter });
    if (i.screensOffAfter > 0) s.push({ action: "screensOff", after: i.screensOffAfter });
    if (i.suspendAfter > 0) s.push({ action: "suspend", after: i.suspendAfter });
    return s;
}
