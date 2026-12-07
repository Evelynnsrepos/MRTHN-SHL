// Unit tests for the shell's pure JS logic. Run: node tests/run.mjs
import { readFileSync } from "node:fs";
import vm from "node:vm";
import strictAssert from "node:assert/strict";
const assert = { ...strictAssert, deepEqual: (a, b, m) => strictAssert.equal(JSON.stringify(a), JSON.stringify(b), m), equal: strictAssert.equal };

const root = new URL("../shell/Services/", import.meta.url);
function load(name) {
    const src = readFileSync(new URL(name, root), "utf8").replace(/^\.pragma library\s*/, "");
    const ctx = {};
    vm.runInNewContext(src, ctx);
    return ctx;
}

const niri = load("niri.js");
const config = load("config.js");
const text = load("text.js");
const notifs = load("notifs.js");
const launcher = load("launcher.js");
const binds = load("binds.js");
const pal = load("palette.js");
let passed = 0;
function test(name, fn) { fn(); passed++; }

// --- niri reducer ---
const wsEvent = { WorkspacesChanged: { workspaces: [
    { id: 3, idx: 2, name: null, output: "DP-2", is_urgent: false, is_active: false, is_focused: false, active_window_id: null },
    { id: 1, idx: 1, name: "Steam", output: "DP-2", is_urgent: false, is_active: true, is_focused: true, active_window_id: 10 },
    { id: 7, idx: 1, name: null, output: "DP-1", is_urgent: false, is_active: true, is_focused: false, active_window_id: null },
] } };
const winEvent = { WindowsChanged: { windows: [
    { id: 10, title: "a", app_id: "steam", pid: 1, workspace_id: 1, is_focused: true, is_floating: false, is_urgent: false, layout: {} },
    { id: 11, title: null, app_id: null, pid: null, workspace_id: 3, is_focused: false, is_floating: true, is_urgent: false, layout: {} },
] } };

test("workspaces sorted by output then idx", () => {
    const s = niri.reduce(niri.emptyState(), wsEvent);
    assert.deepEqual(s.workspaces.map(w => w.id), [7, 1, 3]);
    assert.equal(s.workspaces[1].name, "Steam");
});

test("windows + focus", () => {
    let s = niri.reduce(niri.reduce(niri.emptyState(), wsEvent), winEvent);
    assert.equal(s.focusedWindowId, 10);
    assert.equal(s.windows[1].title, "");
    s = niri.reduce(s, { WindowFocusChanged: { id: 11 } });
    assert.equal(s.focusedWindowId, 11);
    assert.deepEqual(s.windows.map(w => w.isFocused), [false, true]);
    s = niri.reduce(s, { WindowFocusChanged: { id: null } });
    assert.equal(s.focusedWindowId, null);
});

test("workspace activation stays per output", () => {
    let s = niri.reduce(niri.emptyState(), wsEvent);
    s = niri.reduce(s, { WorkspaceActivated: { id: 3, focused: true } });
    const byId = Object.fromEntries(s.workspaces.map(w => [w.id, w]));
    assert.equal(byId[3].isActive, true);
    assert.equal(byId[1].isActive, false);
    assert.equal(byId[7].isActive, true, "other monitor untouched");
    assert.equal(byId[3].isFocused, true);
    assert.equal(byId[1].isFocused, false);
});

test("open, change, close windows", () => {
    let s = niri.reduce(niri.reduce(niri.emptyState(), wsEvent), winEvent);
    s = niri.reduce(s, { WindowOpenedOrChanged: { window: { id: 12, title: "new", app_id: "kitty", workspace_id: 3, is_focused: true } } });
    assert.equal(s.windows.length, 3);
    assert.equal(s.focusedWindowId, 12);
    assert.equal(s.windows.filter(w => w.isFocused).length, 1);
    s = niri.reduce(s, { WindowOpenedOrChanged: { window: { id: 12, title: "renamed", app_id: "kitty", workspace_id: 3, is_focused: true } } });
    assert.equal(s.windows.length, 3);
    assert.equal(s.windows.find(w => w.id === 12).title, "renamed");
    s = niri.reduce(s, { WindowClosed: { id: 12 } });
    assert.equal(s.windows.length, 2);
    assert.equal(s.focusedWindowId, null);
});

test("occupied workspaces per output", () => {
    const s = niri.reduce(niri.reduce(niri.emptyState(), wsEvent), winEvent);
    const dp2 = niri.workspacesFor(s, "DP-2");
    assert.deepEqual(dp2.map(w => [w.id, w.isOccupied]), [[1, true], [3, true]]);
    assert.deepEqual(niri.workspacesFor(s, "DP-1").map(w => w.isOccupied), [false]);
});

test("unknown events and junk are ignored", () => {
    const s = niri.reduce(niri.emptyState(), wsEvent);
    assert.equal(niri.reduce(s, { SomeFutureEvent: { x: 1 } }), s);
    assert.equal(niri.reduce(s, null), s);
    assert.equal(niri.reduce(s, { WorkspaceActivated: { id: 999, focused: true } }), s);
    assert.equal(niri.parseLine("{not json"), null);
    assert.equal(niri.parseLine("   "), null);
    assert.equal(JSON.stringify(niri.parseLine('{"Ok":"Handled"}')), '{"Ok":"Handled"}');
});

test("overview + keyboard layouts", () => {
    let s = niri.reduce(niri.emptyState(), { OverviewOpenedOrClosed: { is_open: true } });
    assert.equal(s.overviewOpen, true);
    s = niri.reduce(s, { KeyboardLayoutsChanged: { keyboard_layouts: { names: ["German", "English (US)"], current_idx: 1 } } });
    assert.deepEqual(s.keyboardLayouts, ["German", "English (US)"]);
    s = niri.reduce(s, { KeyboardLayoutSwitched: { idx: 0 } });
    assert.equal(s.keyboardLayoutIdx, 0);
});

test("refresh rates from an Outputs reply", () => {
    const reply = { Ok: { Outputs: {
        "DP-2": { current_mode: 1, modes: [{ refresh_rate: 59951 }, { refresh_rate: 179998 }] },
        "DP-9": { current_mode: null, modes: [{ refresh_rate: 60000 }] },
    } } };
    assert.deepEqual(niri.refreshRates(reply), { "DP-2": 179.998 });
    assert.deepEqual(niri.refreshRates({ Err: "nope" }), {});
    assert.deepEqual(niri.refreshRates(null), {});
});

// --- config ---
test("config defaults and validation", () => {
    assert.equal(config.parse("").config.channel, "LIME");
    let r = config.parse('{"version":1,"channel":"RED","intensity":"calm","extra":true}');
    assert.equal(r.config.channel, "RED");
    assert.equal(r.config.intensity, "calm");
    assert.equal(r.warnings.length, 0);
    r = config.parse('{"channel":"PURPLE","intensity":42}');
    assert.equal(r.config.channel, "LIME");
    assert.equal(r.config.intensity, "full");
    assert.equal(r.warnings.length, 2);
    r = config.parse("{broken");
    assert.equal(r.config.intensity, "full");
    assert.equal(r.warnings.length, 1);
    assert.equal(config.parse("[1,2]").warnings.length, 1);
});

// --- untrusted text ---
test("text cleaning", () => {
    assert.equal(text.clean(null), "");
    assert.equal(text.clean("ok‮txt.exe"), "oktxt.exe");
    assert.equal(text.clean("a\u0000b\nc"), "ab\nc");
    assert.equal(text.clean("x".repeat(600)).length, 512);
    assert.equal(text.clean("abcdef", 4), "abc…");
});

// --- notifications ---
test("popup rate limit per app", () => {
    let b = {}, r;
    for (let i = 0; i < 4; i++) { r = notifs.allowPopup(b, "chat", 1000 + i, false, 1); b = r.burst; assert.equal(r.allow, true); }
    r = notifs.allowPopup(b, "chat", 1010, false, 1); b = r.burst;
    assert.equal(r.allow, false, "5th in 10 s is history-only");
    assert.equal(notifs.allowPopup(b, "mail", 1011, false, 1).allow, true, "other apps unaffected");
    assert.equal(notifs.allowPopup(b, "chat", 1012, false, 2).allow, true, "critical always pops");
    assert.equal(notifs.allowPopup(b, "chat", 20000, false, 1).allow, true, "window expires");
});

test("do not disturb", () => {
    assert.equal(notifs.allowPopup({}, "a", 0, true, 1).allow, false);
    assert.equal(notifs.allowPopup({}, "a", 0, true, 2).allow, true);
});

test("timeouts", () => {
    assert.equal(notifs.timeoutFor(-1, 1), 6000);
    assert.equal(notifs.timeoutFor(0, 1), 6000);
    assert.equal(notifs.timeoutFor(1, 1), 2000);
    assert.equal(notifs.timeoutFor(5, 1), 5000);
    assert.equal(notifs.timeoutFor(999, 1), 30000);
    assert.equal(notifs.timeoutFor(5, 2), 0);
});

test("history order, replace, cap", () => {
    let h = [];
    for (let i = 0; i < 105; i++) h = notifs.pushHistory(h, { id: i });
    assert.equal(h.length, 100);
    assert.equal(h[0].id, 104);
    h = notifs.pushHistory(h, { id: 50, v: 2 });
    assert.equal(h[0].id, 50);
    assert.equal(h.filter(e => e.id === 50).length, 1);
    assert.equal(notifs.removeHistory(h, 50).length, 99);
});

test("only local images", () => {
    assert.equal(notifs.safeImage("/home/x/a.png"), "file:///home/x/a.png");
    assert.equal(notifs.safeImage("image://qsimage/1"), "image://qsimage/1");
    assert.equal(notifs.safeImage("https://evil.example/p.png"), "");
    assert.equal(notifs.safeImage("http://x"), "");
    assert.equal(notifs.safeImage(""), "");
    assert.equal(notifs.safeImage("file:///tmp/a.png"), "file:///tmp/a.png");
});

test("binds: chords normalize, injection is refused", () => {
    assert.equal(binds.normalize("Shift+mod+d"), null);                 // modifier names are case-sensitive
    assert.equal(binds.normalize("Shift+Mod+d"), "Mod+Shift+D");
    assert.equal(binds.normalize("Control+Alt+Page_Up"), "Ctrl+Alt+Page_Up");
    assert.equal(binds.normalize(""), "");
    assert.equal(binds.normalize('Mod+D { spawn "sh"; }'), null);
    assert.equal(binds.normalize("Mod+Mod+D"), null);
    assert.equal(binds.normalize(42), null);
    assert.equal(binds.normalize("D"), null);                          // bare letters would eat typing
    assert.equal(binds.normalize("Shift+D"), null);
    assert.equal(binds.normalize("F9"), "F9");
    assert.equal(binds.normalize("XF86AudioMute"), "XF86AudioMute");
});

test("binds: file parse keeps good chords, defaults the rest", () => {
    const r = binds.parse('{"version":1,"binds":{"launcher":"Mod+Space","overview":"Mod+;rm","nope":"Mod+Z"}}');
    assert.equal(r.binds.launcher, "Mod+Space".replace("Space", "Space"));
    assert.equal(r.binds.overview, "Mod+A");
    assert.equal(r.warnings.length, 2);
    assert.equal(binds.parse("{bad").binds.launcher, "Mod+D");
    const round = binds.parse(binds.serialize(r.binds));
    assert.equal(round.binds.launcher, r.binds.launcher);
    assert.equal(round.warnings.length, 0);
});

test("binds: conflicts and KDL output", () => {
    const b = binds.defaults();
    b.overview = "Mod+D";
    const c = binds.conflicts(b);
    assert.equal(!!c.launcher && !!c.overview, true);
    assert.equal(!!c.dashboard, false);
    const k = binds.toKdl(binds.defaults(), '/nix/store/x"y/bin/mrthn-shl');
    assert.equal(k.includes('Mod+D hotkey-overlay-title="MRTHN: Launcher" { spawn "/nix/store/x\\"y/bin/mrthn-shl" "ipc" "launcher"; }'), true);
    assert.equal(k.includes(`"volume" "up"`), false);                     // unbound actions are left out
});

test("binds: Qt key events map to niri key names", () => {
    assert.equal(binds.keyName(68, "d"), "D");
    assert.equal(binds.keyName(16777265, ""), "F2");
    assert.equal(binds.keyName(33, "!"), "1");
    assert.equal(binds.keyName(16777249, ""), "");
    assert.deepEqual(binds.modsFrom(0x10000000 | 0x02000000), ["Mod", "Shift"]);
});

test("terminal setting is a plain string or nothing", () => {
    assert.equal(config.parse("").config.terminal, "");
    assert.equal(config.parse('{"terminal": " foot "}').config.terminal, "foot");
    const r = config.parse('{"terminal": ["sh", "-c"]}');
    assert.equal(r.config.terminal, "");
    assert.equal(r.warnings.length, 1);
});

test("clipboard history is opt-in and needs a real boolean", () => {
    assert.equal(config.parse("").config.clipboard, false);
    assert.equal(config.parse('{"clipboard": true}').config.clipboard, true);
    const r = config.parse('{"clipboard": "yes"}');
    assert.equal(r.config.clipboard, false);
    assert.equal(r.warnings.length, 1);
});

// --- launcher ---
const apps = [
    { id: "firefox", name: "Firefox", genericName: "Web Browser", keywords: ["internet"] },
    { id: "foot", name: "Foot", genericName: "Terminal" },
    { id: "org.gnome.Files", name: "Files", comment: "Access and organize files" },
    { id: "steam", name: "Steam" },
    { id: "ff-dev", name: "Firefox Developer Edition" },
];

test("launcher ranks name prefix, then words, then other fields", () => {
    assert.deepEqual(launcher.filter(apps, "fir").map(a => a.id), ["firefox", "ff-dev"]);
    assert.deepEqual(launcher.filter(apps, "dev").map(a => a.id), ["ff-dev"]);
    assert.deepEqual(launcher.filter(apps, "terminal").map(a => a.id), ["foot"]);
    assert.deepEqual(launcher.filter(apps, "stm").map(a => a.id), ["steam"], "letters in order");
    assert.deepEqual(launcher.filter(apps, "zzz"), []);
    assert.equal(launcher.filter(apps, "", 2).length, 2);
});

test("calculator evaluates arithmetic and rejects anything else", () => {
    assert.equal(launcher.calc("2+3*4"), "14");
    assert.equal(launcher.calc("(2+3)*4"), "20");
    assert.equal(launcher.calc("2^3^2"), "512");
    assert.equal(launcher.calc("-2^2"), "-4");
    assert.equal(launcher.calc("10 % 4"), "2");
    assert.equal(launcher.calc("0.1+0.2"), "0.3");
    assert.equal(launcher.calc("1,5*2"), "3");
    assert.equal(launcher.calc("1/0"), null);
    assert.equal(launcher.calc("2+"), null);
    assert.equal(launcher.calc("alert(1)"), null);
    assert.equal(launcher.calc("constructor"), null);
    assert.equal(launcher.calc(""), null);
});

// --- wallpaper colors ---
test("palette: vivid swatches give a loud main, distinct accent, dark tinted bg", () => {
    const p = pal.fromSwatches([
        { r: 0.5, g: 0.5, b: 0.5 },          // grey: ignored
        { r: 0.05, g: 0.05, b: 0.06 },       // near black: ignored
        { r: 0.1, g: 0.3, b: 0.8 },          // blue, the most vivid
        { r: 0.15, g: 0.35, b: 0.75 },       // another blue: too close for the accent
        { r: 0.7, g: 0.55, b: 0.3 },         // muted orange
    ]);
    assert.equal(pal.isColor(p.main) && pal.isColor(p.accent) && pal.isColor(p.bg), true);
    const h = c => pal.hsl({ r: parseInt(c.slice(1, 3), 16) / 255, g: parseInt(c.slice(3, 5), 16) / 255, b: parseInt(c.slice(5, 7), 16) / 255 });
    assert.equal(Math.abs(h(p.main).h - 224) < 6, true, "main stays blue: " + p.main);
    assert.equal(Math.abs(h(p.accent).h - 36) < 6, true, "accent is the orange: " + p.accent);
    assert.equal(h(p.bg).l < 0.06, true);
    assert.equal(p.ink, "#F2F2EE");
});
test("palette: grey or broken input falls back (null)", () => {
    assert.equal(pal.fromSwatches([{ r: 0.4, g: 0.4, b: 0.4 }]), null);
    assert.equal(pal.fromSwatches([]), null);
    assert.equal(pal.fromSwatches([null, { r: "x" }]), null);
    const one = pal.fromSwatches([{ r: 0.8, g: 0.1, b: 0.1 }]);
    assert.equal(one.accent, "#F2F2EE");                       // no second hue: paper accent
});
test("config: colors validated, bad values warned and dropped", () => {
    const r = config.validate({ colors: { source: "wallpaper", wallpaper: "~/Pictures/w.png", main: "#FF00AA", accent: "red", bg: "#12345678", alarm: "#zzzzzz" } });
    assert.equal(r.config.colors.source, "wallpaper");
    assert.equal(r.config.colors.wallpaper, "~/Pictures/w.png");
    assert.equal(r.config.colors.main, "#FF00AA");
    assert.equal(r.config.colors.bg, "#12345678");
    assert.equal(r.config.colors.accent, "");
    assert.equal(r.config.colors.alarm, "");
    assert.equal(r.warnings.length, 2);
    assert.equal(config.validate({ colors: { source: "rainbow" } }).config.colors.source, "channel");
    assert.equal(config.validate({ colors: { wallpaper: "a\nb" } }).config.colors.wallpaper, "");
    assert.equal(config.validate({}).config.colors.source, "channel");
});
test("config: settings screen changes are re-validated before writing", () => {
    const base = config.validate({ channel: "RED", colors: { main: "#112233" } }).config;
    const r = config.withChanges(base, { intensity: "calm", colors: { accent: "#ABCDEF", bg: "nope" }, background: "yes" });
    assert.equal(r.config.channel, "RED");                 // untouched values survive
    assert.equal(r.config.colors.main, "#112233");
    assert.equal(r.config.colors.accent, "#ABCDEF");
    assert.equal(r.config.colors.bg, "");                  // refused, with a warning
    assert.equal(r.config.background, false);
    assert.equal(r.warnings.length, 2);
    assert.equal(config.parse(config.serialize(r.config)).config.colors.accent, "#ABCDEF");   // round trip
    assert.equal(base.intensity, "full");                  // input not mutated
});

console.log(`ok ${passed} tests`);
