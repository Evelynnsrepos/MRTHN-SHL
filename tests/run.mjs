// Unit tests for the shell's pure JS logic. Run: node tests/run.mjs
import { readFileSync, readdirSync } from "node:fs";
import vm from "node:vm";
import strictAssert from "node:assert/strict";
const assert = { ...strictAssert, deepEqual: (a, b, m) => strictAssert.equal(JSON.stringify(a), JSON.stringify(b), m), equal: strictAssert.equal };

const root = new URL("../shell/Services/", import.meta.url);
function load(name) {
    let src = readFileSync(new URL(name, root), "utf8").replace(/^\.pragma library\s*/, "");
    const ctx = {};
    // `.import "x.js" as X` (QML JS libraries) -> X is that file's context
    src = src.replace(/^\.import "([\w.]+\.js)" as (\w+)\s*$/gm, (_, file, as) => { ctx[as] = load(file); return ""; });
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
const app = load("apptheme.js");
const cal = load("calendar.js");
const lines = load("lines.js");
const sys = load("sys.js");
const layout = load("layout.js");
const sky = load("sky.js");
const kit = load("kit.js");
const cava = load("cava.js");
const feat = load("features.js");
const priv = load("privacy.js");
const sets = load("settings.js");
const r4u = load("read4u.js");
const media = load("media.js");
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

test("window layout, strip order and focus ages", () => {
    let s = niri.reduce(niri.emptyState(), { WindowsChanged: { windows: [
        { id: 1, title: "a", app_id: "kitty", workspace_id: 3, is_focused: true, layout: { pos_in_scrolling_layout: [2, 1], tile_size: [800, 600], tile_pos_in_workspace_view: [16, 16] }, focus_timestamp: { secs: 100, nanos: 0 } },
        { id: 2, title: "b", app_id: "zen", workspace_id: 3, layout: { pos_in_scrolling_layout: [1, 1], tile_size: [400, 600], tile_pos_in_workspace_view: null }, focus_timestamp: { secs: 40, nanos: 500000000 } },
        { id: 3, title: "c", app_id: "mpv", workspace_id: 3, is_floating: true, layout: { pos_in_scrolling_layout: null, tile_size: [300, 200] } },
        { id: 4, title: "d", app_id: "old", workspace_id: 3 }
    ] } });
    assert.deepEqual(niri.stripOf(s, 3).map(w => w.id), [2, 1]);
    const a = s.windows.find(w => w.id === 1).layout;
    assert.deepEqual([a.col, a.row, a.w, a.x, a.onScreen], [2, 1, 800, 16, true]);
    assert.equal(s.windows.find(w => w.id === 2).layout.onScreen, false);
    s = niri.reduce(s, { WindowLayoutsChanged: { changes: [[2, { pos_in_scrolling_layout: [1, 1], tile_size: [400, 600], tile_pos_in_workspace_view: [-380, 16] }]] } });
    assert.equal(s.windows.find(w => w.id === 2).layout.x, -380);
    assert.equal(s.windows.find(w => w.id === 1).layout.x, 16);
    assert.equal(niri.focusAge(s, s.windows.find(w => w.id === 1), 9), 0);
    assert.equal(niri.focusAge(s, s.windows.find(w => w.id === 2), 10), 69.5);
    assert.equal(niri.focusAge(s, s.windows.find(w => w.id === 4), 10), -1);
    s = niri.reduce(s, { WindowFocusTimestampChanged: { id: 2, focus_timestamp: { secs: 120, nanos: 0 } } });
    assert.equal(s.windows.find(w => w.id === 2).focusStamp, 120);
    assert.deepEqual([0, 3, 42, 720, 7300, -1].map(niri.ageText), ["now", "now", "42s", "12m", "2h", ""]);
});

test("column band: a stacked tile's spot from sizes alone", () => {
    const t = (id, row, h, focused) => ({ id, app_id: "x", workspace_id: 1, is_focused: !!focused, layout: { pos_in_scrolling_layout: [1, row], tile_size: [800, h] } });
    let s = niri.reduce(niri.emptyState(), { WindowsChanged: { windows: [t(1, 1, 300), t(2, 2, 500, true), t(3, 1, 1000)] } });
    s.windows.find(w => w.id === 3).layout.col = 2;
    // 1000 tall area from y 40: gaps (1000 - 800) / 3
    const b = niri.columnBand(s, s.windows.find(w => w.id === 2), 40, 1000);
    assert.equal(Math.round(b.y * 3), Math.round((40 + 200 / 3 + 300 + 200 / 3) * 3));
    assert.equal(b.h, 500);
    assert.equal(niri.columnBand(s, s.windows.find(w => w.id === 3), 40, 1000), null);   // lone tile
    assert.equal(niri.columnBand(s, s.windows.find(w => w.id === 2), 40, 600), null);    // tabbed: overlap
});

test("strip layout: tiled spots rebuilt from sizes and the view's scroll", () => {
    const t = (id, col, w, focused) => ({ id, app_id: "x", workspace_id: 1, is_focused: !!focused, layout: { pos_in_scrolling_layout: [col, 1], tile_size: [w, 1048] } });
    let s = niri.reduce(niri.emptyState(), { WindowsChanged: { windows: [t(1, 1, 1000, true), t(2, 2, 1000), t(3, 3, 1000)] } });
    const ws = { id: 1, activeWindowId: 1 }, area = { x: 30, y: 20, w: 2500, h: 1080 };
    // gap from the full-height tile: (1080 - 1048) / 2
    let r = niri.stripLayout(s, ws, area);
    assert.equal(r.gap, 16);
    assert.deepEqual(r.boxes[1], { x: 46, y: 36, w: 1000, h: 1048 });
    assert.equal(r.boxes[2].x, 46 + 1016);
    // column 3 is cut off on the right: the view moves right just enough
    r = niri.stripLayout(s, { id: 1, activeWindowId: 3 }, area, r.view);
    assert.equal(r.boxes[3].x + 1000 + 16, 30 + 2500);
    // back to column 2: fully visible, so the view stays
    const v = r.view;
    r = niri.stripLayout(s, { id: 1, activeWindowId: 2 }, area, v);
    assert.equal(r.view, v);
    assert.equal(niri.stripLayout(s, { id: 9 }, area), null);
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

test("veil never covers a window stacked above (a dialog over its parent)", () => {
    const L = (x, y, w, h) => ({ x: x, y: y, w: w, h: h, onScreen: true });
    const parent = { id: 1, isFloating: false, isFocused: false, layout: L(0, 0, 1000, 800) };
    const dialog = { id: 2, isFloating: true, isFocused: true, layout: L(300, 200, 400, 300) };
    const other = { id: 3, isFloating: false, isFocused: false, layout: L(1010, 0, 500, 800) };
    const rects = niri.veilRects([parent, dialog, other]);
    const covers = (px, py) => rects.some(r => px >= r.x && px < r.x + r.w && py >= r.y && py < r.y + r.h);
    assert.ok(!covers(500, 350), "dialog stays clear");
    assert.ok(covers(100, 100) && covers(900, 700) && covers(1200, 400), "the rest is veiled");
    assert.equal(rects.reduce((n, r) => n + r.w * r.h, 0), 1000 * 800 - 400 * 300 + 500 * 800);
    // focus back on the parent: the unfocused dialog above it is veiled, the parent is not
    const back = niri.veilRects([{ ...parent, isFocused: true }, { ...dialog, isFocused: false }]);
    assert.deepEqual(back, [{ x: 300, y: 200, w: 400, h: 300 }]);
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
    assert.equal(notifs.timeoutFor(1, 1), 1000);
    assert.equal(notifs.timeoutFor(0, 1, 9000), 9000);
    assert.equal(notifs.timeoutFor(5, 1), 5000);
    assert.equal(notifs.timeoutFor(999, 1), 120000);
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
    // a dark blue scene with a light cyan glow (her wallhaven-wedkd7): blue, not the glow
    const hx = s => ({ r: parseInt(s.slice(0, 2), 16) / 255, g: parseInt(s.slice(2, 4), 16) / 255, b: parseInt(s.slice(4, 6), 16) / 255 });
    const space = pal.fromSwatches(["000207", "02080E", "04070E", "080A11", "050E19", "0E101C", "101627", "1A192D", "152F45", "2A3042",
                                    "235868", "368C98", "69868C", "80A9AE", "A4C5C7", "D3E2DD"].map(hx));
    const mh = pal.hsl(hx(space.main.slice(1))).h;
    assert.equal(mh > 200 && mh < 240, true, "main is blue: " + space.main);
    assert.equal(space.accent, "#F2F2EE");                     // its pale mint is too washed out for an accent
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
    assert.equal(r.config.background, true);               // refused, back to the default (the shell draws the wallpaper)
    assert.equal(r.warnings.length, 2);
    assert.equal(config.parse(config.serialize(r.config)).config.colors.accent, "#ABCDEF");   // round trip
    assert.equal(base.intensity, "full");                  // input not mutated
});

// --- app theming ---
const CHANNELS = {   // copy of Theme.qml's channels, alarm = palette red
    RED:    ["#050507", "#FF2A1F", "#F2EA10", "#F2F2EE"], LIME:   ["#050507", "#7FD400", "#F2F2EE", "#F2F2EE"],
    UPLINK: ["#06082A", "#1428FF", "#3CF05A", "#F2F2EE"], SIGNAL: ["#F2EA10", "#FF2A1F", "#050507", "#050507"],
    VOX:    ["#FF2E9A", "#F2EA10", "#050507", "#050507"], NEURO:  ["#050507", "#7A2BFF", "#36E6D4", "#F2F2EE"]
};
const tplDir = new URL("../shell/AppTheme/templates/", import.meta.url);
// every template the shell ships, so a new one with an unknown color name fails here, not on a desktop
const templates = ["gtk3.css", "gtk4.css", "qtct.conf", "kcolorscheme.colors", "niri.kdl", "alacritty.toml", "btop.theme", "fuzzel.conf", "discord-midnight.css",
    "spicetify.css", "vivaldi.css", "zen-userChrome.css", "zen-userContent.css", "kate.theme"].map(f => readFileSync(new URL(f, tplDir), "utf8"));
test("apptheme: every channel renders every template, readable", () => {
    Object.entries(CHANNELS).forEach(([name, [bg, main, accent, ink]]) => {
        const { dark, tokens: t } = app.tokens({ bg, main, accent, ink, alarm: "#FF2A1F" });
        assert.equal(dark, ink === "#F2F2EE", name);
        Object.values(t).forEach(v => assert.match(v, /^#[0-9A-F]{6}$/, name));
        templates.forEach(tpl => assert.doesNotMatch(app.render(tpl, t), /\{\{/, name));
        JSON.parse(app.render(templates[templates.length - 1], t));   // kate.theme must stay valid JSON
        const ty = JSON.parse(app.render(readFileSync(new URL("tympanicz.json", tplDir), "utf8"), t));
        assert.equal(ty.theme, "signal", name);                       // Tympanicz: our look, never the one Noctalia's template picks
        assert.equal(ty.accent, t.primary, name);
        ["primary", "secondary", "tertiary", "error", "terminal_normal_red", "terminal_normal_green", "terminal_normal_blue", "terminal_normal_magenta", "terminal_normal_cyan"]
            .forEach(k => assert.ok(app.contrast(t[k], t.surface) >= 3, name + " " + k));
        assert.equal(t.terminal_normal_blue, t.primary, name);        // prompts and fish follow the palette
        ["primary", "secondary", "error"].forEach(k => assert.ok(app.contrast(t[k], t["on_" + k]) >= 4.5, name + " on_" + k));
        assert.ok(app.contrast(t.on_surface, t.surface) >= 4.5, name);   // the channel's own bg/ink pair
        for (const f of [app.foot(t), app.kitty(t), app.ghostty(t), app.steamCss(t), app.spicetifyIni(t)]) assert.doesNotMatch(f, /undefined|NaN/, name);
    });
});
test("apptheme: pinned #AARRGGBB colors drop the alpha; unknown template names throw", () => {
    assert.equal(app.tokens({ bg: "#FF050507", main: "#807FD400", accent: "#F2F2EE", ink: "#F2F2EE", alarm: "#FF2A1F" }).tokens.background, "#050507");
    assert.throws(() => app.render("{{colors.nope.default.hex}}", {}));
    const t = app.tokens({ bg: "#050507", main: "#7FD400", accent: "#F2F2EE", ink: "#F2F2EE", alarm: "#FF2A1F" }).tokens;
    assert.equal(app.render("{{colors.primary.default.hex_stripped}} {{colors.primary.default.rgb_csv}}", t), "7FD400 127,212,0");
    assert.match(app.steamCss(t), /--md-sys-color-surface-container-high: rgb\(\d+, \d+, \d+\);/);
    assert.match(app.ghostty(t), /^palette = 15=#[0-9A-F]{6}$/m);
});
test("apptheme: hooking up config files is idempotent and keeps the user's lines", () => {
    const imp = '@import url("mrthn.css");';
    assert.equal(app.ensureLine("", imp), imp + "\n");
    const g = app.ensureLine('@import url("noctalia.css");\n', imp);
    assert.equal(g, '@import url("noctalia.css");\n\n' + imp + "\n");     // after Noctalia's, so ours wins
    assert.equal(app.ensureLine(g, imp), null);
    const inc = "include=~/.config/foot/themes/mrthn";
    assert.equal(app.ensureFootInclude("", inc), inc + "\n");
    assert.equal(app.ensureFootInclude("[main]\nfont=x\n", inc), inc + "\n[main]\nfont=x\n");
    const f = app.ensureFootInclude("[main]\ninclude=~/.config/foot/themes/noctalia\nfont=x\n[colors]\nalpha=1\n", inc);
    assert.equal(f, "[main]\ninclude=~/.config/foot/themes/noctalia\n" + inc + "\nfont=x\n[colors]\nalpha=1\n");
    assert.equal(app.ensureFootInclude(f, inc), null);
});
test("apptheme: Spotify scheme and CSS @import placement", () => {
    const t = app.tokens({ bg: "#050507", main: "#7FD400", accent: "#F2F2EE", ink: "#F2F2EE", alarm: "#FF2A1F" }).tokens;
    const ini = app.spicetifyIni(t);
    assert.match(ini, /^\[mrthn\]$/m);
    assert.match(ini, /^button = 7FD400$/m);
    ["text", "main", "button-text", "tab-active-text", "notification-error", "misc"].forEach(k => assert.match(ini, new RegExp("^" + k + " = [0-9A-F]{6}$", "m"), k));
    // every --spice-* our Spotify CSS uses is a key we write (Spotify itself fills in the rgb- twins)
    const css = readFileSync(new URL("spicetify.css", tplDir), "utf8");
    for (const [, k] of css.matchAll(/var\(--spice-([a-z-]+)\)/g)) assert.match(ini, new RegExp("^" + k + " = ", "m"), k);
    const imp = '@import url("mrthn-userChrome.css");', re = /^\s*@import\b/;
    assert.equal(app.ensureFootInclude("", imp, re), imp + "\n");
    assert.equal(app.ensureFootInclude("#a { color: red }\n", imp, re), imp + "\n#a { color: red }\n");
    const two = app.ensureFootInclude('@import url("x.css");\n#a { color: red }\n', imp, re);
    assert.equal(two, '@import url("x.css");\n' + imp + "\n#a { color: red }\n");
    assert.equal(app.ensureFootInclude(two, imp, re), null);
});
test("apptheme: Noctalia user templates are read from its config", () => {
    const toml = '[theme]\nmode = "dark"\n[theme.templates.user.kv]\ninput_path = "~/r/KMaterial.kvconfig"\noutput_path = "~/.config/Kvantum/KMaterial/KMaterial.kvconfig"\n\n' +
        '[theme.templates.user.icons]\ninput_path = "~/r/colors.sh.template"\noutput_path = "~/.cache/k/c.sh"\npost_hook = "bash ~/r/build-icons.sh"  # rebuild\n' +
        '[theme.templates.user.broken]\ninput_path = "x"\n[plugins]\noutput_path = "/nope"\n';
    assert.deepEqual(app.noctaliaTemplates(toml, "/home/e"), [
        { input: "/home/e/r/KMaterial.kvconfig", output: "/home/e/.config/Kvantum/KMaterial/KMaterial.kvconfig" },
        { input: "/home/e/r/colors.sh.template", output: "/home/e/.cache/k/c.sh", hook: "bash ~/r/build-icons.sh" }]);
    assert.deepEqual(app.noctaliaTemplates("", "/h"), []);
    // her real templates only use colors we have
    const t = app.tokens({ bg: "#050507", main: "#7FD400", accent: "#F2F2EE", ink: "#F2F2EE", alarm: "#FF2A1F" }).tokens;
    assert.doesNotMatch(app.render(readFileSync(new URL("yazi-flavor.toml", tplDir), "utf8"), t), /\{\{\s*colors/);
});
test("apptheme: INI merge sets keys in place, adds what is missing, leaves the rest", () => {
    const kg = "[General]\nfont=Inter,10\nColorScheme=Noctalia\n\n[Colors:View]\nBackgroundNormal=1,2,3\n# mine\nCustom=keep\n\n[Icons]\nTheme=Papirus\n";
    const out = app.iniMerge(kg, { General: { ColorScheme: "MRTHN" }, "Colors:View": { BackgroundNormal: "5,5,7", ForegroundNormal: "242,242,238" }, "Colors:Window": { BackgroundNormal: "5,5,7" } });
    assert.equal(out, "[General]\nfont=Inter,10\nColorScheme=MRTHN\n\n[Colors:View]\nBackgroundNormal=5,5,7\n# mine\nCustom=keep\nForegroundNormal=242,242,238\n\n[Icons]\nTheme=Papirus\n\n[Colors:Window]\nBackgroundNormal=5,5,7\n");
    assert.equal(app.iniMerge(out, { General: { ColorScheme: "MRTHN" } }), null);
    assert.equal(app.iniMerge("", { Appearance: { custom_palette: "true" } }), "[Appearance]\ncustom_palette=true\n");
    const scheme = app.iniParse(app.render(templates[3], app.tokens({ bg: "#050507", main: "#7FD400", accent: "#F2F2EE", ink: "#F2F2EE", alarm: "#FF2A1F" }).tokens));
    assert.equal(scheme.General.ColorScheme, "MRTHN");
    assert.equal(scheme["Colors:Button"].DecorationFocus, "127,212,0");
});

// --- calendar ---
test("calendar: reader output is checked and trimmed", () => {
    assert.equal(cal.parse("nope").error, "calendar reader gave no answer");
    assert.equal(cal.parse('{"ok":false,"error":"evolution-data-server is not running"}').error, "evolution-data-server is not running");
    const r = cal.parse(JSON.stringify({ ok: true, events: [
        { calendar: "Work", color: "#7fd400", summary: "B\nlate", start: 200, end: 300, allDay: false },
        { calendar: "W", color: "red", summary: "x".repeat(500), start: 100, end: 50, allDay: true },
        { summary: "no times" }, null
    ] }));
    assert.equal(r.events.length, 2);
    assert.equal(r.events[0].summary.length, 120);           // sorted by start, long text cut
    assert.equal(r.events[0].color, "");                     // not a hex color
    assert.equal(r.events[0].end, r.events[0].start);        // end before start clamped
    assert.equal(r.events[1].summary, "B late");             // newlines flattened
    assert.equal(r.events[1].start, 200000);                 // seconds -> ms
});
test("calendar: countdown to the next timed event", () => {
    const M = 60000, ev = [{ start: 0, end: 86400000, allDay: true }, { start: 100 * M, end: 160 * M, allDay: false }, { start: 9000 * M, end: 9100 * M, allDay: false }];
    assert.equal(cal.next(ev, 75 * M).label, "IN 25M");
    assert.equal(cal.next(ev, 75 * M).soon, 1 - 25 / 60);
    assert.equal(cal.next(ev, -25 * M).label, "IN 2H 05M");
    assert.equal(cal.next(ev, -25 * M).soon, 0);
    assert.equal(cal.next(ev, 120 * M).label, "NOW // 40M LEFT");
    assert.equal(cal.next(ev, 200 * M).label, "IN 6D 2H");
    assert.equal(cal.next(ev, 9200 * M), null);
});
test("niri: alt-tab order is most recently focused first", () => {
    const w = [{ id: 1, focusStamp: 5 }, { id: 2, focusStamp: 9 }, { id: 3, focusStamp: 0 }, { id: 4, focusStamp: 7, isFocused: true }, { id: 5, focusStamp: 0 }];
    assert.deepEqual(niri.mru(w).map(x => x.id), [4, 2, 1, 3, 5]);
    assert.deepEqual(niri.mru(null), []);
});
test("calendar: ISO week numbers", () => {
    assert.equal(cal.week(new Date(2026, 11, 15)), 51);
    assert.equal(cal.week(new Date(2027, 0, 1)), 53);     // 2026 has 53 weeks
    assert.equal(cal.week(new Date(2025, 11, 29)), 1);    // Monday of 2026's week 1
});
test("calendar: the day line holds today's timed events, placed by start time", () => {
    const d = (h, m) => new Date(2026, 11, 15, h, m).getTime();
    const ev = [{ summary: "Stand-up", start: d(10, 30), end: d(11, 0), allDay: false },
                { summary: "Birthday", start: d(0, 0), end: d(24, 0), allDay: true },
                { summary: "Raid", start: d(19, 30), end: d(22, 0), allDay: false },
                { summary: "Tomorrow", start: d(33, 0), end: d(34, 0), allDay: false }];
    const line = cal.dayLine(ev, d(16, 42));
    assert.deepEqual(line.map(e => [e.summary, e.time, e.done]), [["Stand-up", "10:30", true], ["Raid", "19:30", false]]);
    assert.equal(line[0].at, 10.5 / 24);
});
test("features: old dashboard style names still load", () => {
    const c = {}, w = [];
    feat.validateInto(c, { dashboard: { style: "column" } }, m => w.push(m));
    assert.equal(c.dashboard.style, "trajectory");
    assert.deepEqual(w, []);
});


test("calendar: busy days, upcoming and labels", () => {
    const D = (y, m, d, h = 0) => new Date(y, m, d, h).getTime();
    const ev = [
        { start: D(2026, 11, 7, 17), end: D(2026, 11, 7, 18), allDay: false },
        { start: D(2026, 11, 8), end: D(2026, 11, 9), allDay: true },              // one all-day: only the 8th
        { start: D(2026, 10, 30, 22), end: D(2026, 11, 2, 1), allDay: false },      // from last month into the 2nd
        { start: D(2027, 0, 1), end: D(2027, 0, 2), allDay: true }
    ];
    assert.deepEqual(Object.keys(cal.busyDays(ev, 2026, 11)).map(Number).sort((a, b) => a - b), [1, 2, 7, 8]);
    const now = D(2026, 11, 7, 12);
    assert.equal(cal.upcoming(ev, now, 2).length, 2);
    assert.equal(cal.when(ev[0], now), "TODAY 17:00");
    assert.equal(cal.when(ev[1], now), "TMRW ALL DAY");
    assert.equal(cal.when(ev[0], D(2026, 11, 7, 17, 30)), "NOW");
    assert.equal(cal.when(ev[3], now), "01.01 ALL DAY");
    assert.equal(cal.when({ start: D(2026, 11, 10, 9), end: D(2026, 11, 10, 10), allDay: false }, now), "THU 09:00");
});

test("line kit geometry", () => {
    const near = (a, b) => a.forEach((v, i) => assert.ok(Math.abs(v - b[i]) < 1e-9, a + " vs " + b));
    assert.deepEqual(lines.cable(0, 0, 10, 100, 0.5, true), [0, 0, 0, 50, 10, 50, 10, 100]);
    const c = lines.cable(0, 0, 100, 50);
    near(lines.subCubic(c, 0, 1), c);
    const whole = lines.subCubic(c, 0, 0.5), rest = lines.subCubic(c, 0.5, 1);
    near([whole[6], whole[7]], [rest[0], rest[1]]);                 // halves meet
    near([whole[6], whole[7]], [50, 25]);                            // symmetric cable: midpoint in the middle
    near(lines.subCubic(c, 0.25, 0.75).slice(0, 2), lines.subCubic(c, 0, 0.25).slice(6));
    const r = lines.ragged(8, 7);
    assert.equal(r.length, 8);
    assert.deepEqual(r, lines.ragged(8, 7));
    assert.ok(r.every(v => v >= 0.25 && v <= 1));
    assert.equal(lines.stagger(0, 0, 5), 0);
    assert.equal(lines.stagger(1, 4, 5), 1);
    assert.ok(lines.stagger(0.3, 0, 5) > lines.stagger(0.3, 2, 5));
    assert.equal(lines.stepDigits(2472, 0.3), "24");
    assert.equal(lines.stepDigits(2472, 1), "2472");
    assert.equal(lines.stepDigits(85, 0.01, 3), "0");
    assert.equal(lines.stepDigits(85, 1, 6), "000085");
    assert.equal(lines.stepDigits("0.52", 0.5), "0.");
});

test("proc telemetry parsing", () => {
    const a = sys.cpuSample("cpu  100 0 100 700 100 0 0 0 0 0\ncpu0 1 2 3");
    const b = sys.cpuSample("cpu  200 0 200 800 100 0 0 0 0 0\n");
    assert.deepEqual(a, { busy: 200, total: 1000 });
    assert.equal(sys.cpuPercent(a, b), 67);                         // 200 busy of 300
    assert.equal(sys.cpuPercent(null, b), 0);
    assert.equal(sys.cpuSample("garbage"), null);
    assert.equal(sys.memPercent("MemTotal:  1000 kB\nMemFree: 1 kB\nMemAvailable:   250 kB\n"), 75);
    assert.equal(sys.memPercent(""), 0);
    assert.equal(sys.load1("0.52 0.40 0.30 1/200 999\n"), 0.52);
    assert.equal(sys.uptimeHours("7300.5 100.0\n"), 2);
});

// --- layout ---
test("instrument preset is the default", () => {
    const c = config.parse("{}").config;
    assert.equal(c.layout.preset, "instrument");
    const p = layout.profileFor(c.layout, "DP-2");
    assert.deepEqual(p.edges.top.start.map(layout.widgetId), ["workspaceName", "strip"]);
    assert.equal(p.edges.bottom.size, 22);
    assert.equal(c.screens.targets, true);
});
test("workspace label styles; screen choices validate", () => {
    assert.deepEqual([1, 9, 10, 14, 20, 47, 99].map(layout.cjkNumber), ["一", "九", "十", "十四", "二十", "四十七", "九十九"]);
    assert.deepEqual(layout.SCREEN_CHOICES.wsLabels.map(st => layout.wsLabel(st, "Work", 3)),
        ["Work // 03", "03", "三号区", "第三区画", "Work // 三区"]);
    assert.equal(layout.wsLabel("name", "", 12), "Sector // 12");
    const warns = [];
    const s = layout.validateScreens({ wsLabels: "japanese", frame: "spiral", outline: "ledger", wsLook: "disco" }, w => warns.push(w));
    assert.deepEqual([s.wsLabels, s.frame, s.outline, s.wsLook], ["japanese", "none", "ledger", "band"]);
    assert.equal(warns.length, 2);
});
test("bar widgets mix and match looks", () => {
    assert.equal(layout.widgetLook("clock"), "");
    assert.equal(layout.widgetLook({ id: "clock", look: "plate" }), "plate");
    assert.equal(layout.widgetLook({ id: "clock", look: "ring" }), "");          // a workspace look, not a bar look
    assert.equal(layout.widgetLook({ id: "workspaces", look: "ring" }), "ring");
    assert.deepEqual(layout.stepLook("clock", 1), { id: "clock", look: "plain" });
    assert.equal(layout.stepLook({ id: "clock", look: "plain" }, -1), "clock");    // back to the bar's look
    assert.deepEqual(layout.stepLook({ id: "clock", seconds: true, look: "console" }, 1), { id: "clock", seconds: true });
    assert.deepEqual(layout.stepLook("workspaces", -1), { id: "workspaces", look: "shingle" });
    assert.deepEqual(layout.stepLook({ id: "spectrum", style: "horizon" }, 1), { id: "spectrum", style: "ridge" });   // kit styles step `style`
    assert.equal(layout.widgetLook({ id: "spectrum", style: "ridge" }), "ridge");
});

test("bar look presets load; edge look validates", () => {
    for (const [p, look] of [["plate", "plate"], ["wire", "wire"], ["islands", "slant"], ["ruler", "ruler"], ["console", "console"]]) {
        const warns = [];
        const prof = layout.profileFor(layout.validateLayout({ preset: p }, w => warns.push(w)), "DP-2");
        assert.equal(prof.edges.top.look, look, p);
        assert.deepEqual(warns, [], p);
        assert.ok(["start", "center", "end"].every(k => prof.edges.top[k].every(w => layout.widgetFile(w))), p + " widgets exist");
    }
    const warns = [];
    const l = layout.validateLayout({ preset: "bar", monitors: { "*": { edges: { top: { look: "console" }, bottom: { look: "neon" } } } } }, w => warns.push(w));
    const prof = layout.profileFor(l, "DP-2");
    assert.deepEqual([prof.edges.top.look, prof.edges.bottom.look], ["console", "plain"]);
    assert.equal(warns.length, 1);
});
test("frame preset matches the old frame", () => {
    const p = layout.profileFor({ preset: "frame", monitors: {} }, "DP-2");
    assert.equal(p.edges.left.size, 46);
    assert.equal(p.edges.top.style, "band");
    assert.deepEqual(p.edges.bottom.center, ["windowTitle"]);
    assert.equal(p.dock.mode, "off");
    assert.equal(p.sidebar.mode, "off");
});
test("every preset only uses known widgets", () => {
    layout.PRESET_NAMES.forEach(n => {
        const p = layout.profileFor({ preset: n, monitors: {} }, "X");
        layout.EDGES.forEach(e => layout.SLOTS.forEach(s => p.edges[e][s].forEach(w => assert.ok(layout.widgetFile(w), n + " " + w))));
        if (p.edges.left.style === "none") assert.equal(p.edges.left.size, 0);
        p.sidebar.widgets.forEach(w => assert.ok(layout.kitFile(w), n + " sidebar " + w));
        p.desktop.forEach(w => assert.ok(layout.kitFile(w) && w.x >= 0 && w.x < 1 && w.y >= 0 && w.y < 1, n + " desktop " + w.id));
        assert.equal(p.desktop.length > 0, ["helmet", "pile", "cinema"].includes(n), n);
    });
});
test("a preset with its own desktop shows it, and your widgets come back after it", () => {
    const l = { preset: "instrument", monitors: { "*": { desktop: [{ id: "weather", x: 0.1 }], edges: { top: { size: 20 } } }, "DP-3": {} } };
    const ids = o => layout.profileFor(l, o).desktop.map(w => w.id || w);
    layout.pickPreset(l, l.monitors["DP-3"], "DP-3", "helmet");
    assert.equal(ids("DP-3")[0], "crew");
    assert.deepEqual(ids("DP-2"), ["weather"]);
    layout.pickPreset(l, l.monitors["*"], "*", "pile");
    assert.equal(ids("DP-2")[0], "globe");
    l.monitors["*"].desktop = ["vitals"];                      // moved something on the pile
    layout.pickPreset(l, l.monitors["*"], "*", "cinema");
    assert.equal(ids("DP-2")[0], "checker");
    const again = config.parse(JSON.stringify({ layout: l })).config.layout;
    layout.pickPreset(again, again.monitors["*"], "*", "wire");
    assert.deepEqual(again.monitors["*"], { desktop: [{ id: "weather", x: 0.1 }] });
});
test("monitor overrides merge over presets key by key", () => {
    const r = config.parse(JSON.stringify({ layout: { preset: "bar", monitors: {
        "*": { edges: { top: { size: 50 } } },
        "DP-3": { preset: "vertical", dock: { mode: "autohide" } } } } }));
    assert.deepEqual(r.warnings, []);
    const a = layout.profileFor(r.config.layout, "DP-2"), b = layout.profileFor(r.config.layout, "DP-3");
    assert.equal(a.edges.top.size, 50);
    assert.equal(a.edges.top.style, "bar");
    assert.ok(a.edges.top.end.length > 3);
    assert.equal(b.edges.left.style, "bar");
    assert.equal(b.edges.top.style, "none");
    assert.equal(b.edges.top.size, 0);
    assert.equal(b.dock.mode, "autohide");
    // presets are not mutated by a merge
    assert.equal(layout.profileFor(r.config.layout, "HDMI-A-1").dock.mode, "off");
    assert.equal(layout.PRESETS.bar.edges.top.size, 38);
});
test("bad layout values fall back with warnings", () => {
    const r = config.parse(JSON.stringify({ layout: { preset: "nope", monitors: { "*": {
        edges: { top: { style: "wavy", size: 9999, start: ["clock", "rm -rf", { id: "label", text: "HI", evil: { x: 1 } }] } },
        sidebar: { mode: "pinned", widgets: ["media", "weather2"] }, dock: { pinned: ["firefox", 5] },
        desktop: [{ id: "orbitClock", x: 0.1, y: 0.2 }, "rm -rf"] } } },
        timings: { speed: 10, fast: 50, boot: "maybe" }, screens: { notifications: { corner: "middle", max: 3 }, hud: false } }));
    const t = r.config.layout.monitors["*"].edges.top;
    assert.equal(r.config.layout.preset, "instrument");
    assert.equal(t.style, undefined);
    assert.equal(t.size, undefined);
    assert.deepEqual(t.start, ["clock", { id: "label", text: "HI" }]);
    assert.deepEqual(r.config.layout.monitors["*"].sidebar.widgets, ["media"]);
    assert.deepEqual(r.config.layout.monitors["*"].dock.pinned, ["firefox"]);
    assert.deepEqual(r.config.layout.monitors["*"].desktop, [{ id: "orbitClock", x: 0.1, y: 0.2 }]);
    assert.equal(layout.profileFor(r.config.layout, "Z").desktop.length, 1);
    assert.equal(r.config.timings.speed, 1);
    assert.equal(r.config.timings.fast, 50);
    assert.equal(r.config.timings.boot, "once");
    assert.equal(r.config.screens.notifications.corner, "topRight");
    assert.equal(r.config.screens.notifications.max, 3);
    assert.equal(r.config.screens.hud, false);
    assert.ok(r.warnings.length >= 9, r.warnings.join("|"));
});
test("dock looks mix and match, bad ones fall back", () => {
    const r = config.parse(JSON.stringify({ layout: { monitors: { "*": { dock: { mode: "always", look: "console", cell: "ticks", marker: "blink",
        align: "end", hover: "grow", start: ["clock", "rm -rf"], end: [{ id: "workspaces", look: "ring" }] } } } } }));
    const d = layout.profileFor(r.config.layout, "DP-2").dock;
    assert.equal(d.look, "console"); assert.equal(d.cell, "ticks"); assert.equal(d.align, "end"); assert.equal(d.hover, "grow");
    assert.equal(d.marker, "bar");
    assert.deepEqual(d.start, ["clock"]);
    assert.deepEqual(d.end, [{ id: "workspaces", look: "ring" }]);
    assert.deepEqual(d.pinned, layout.PRESETS.instrument.dock.pinned);
    assert.ok(r.warnings.some(w => /dock.marker/.test(w)) && r.warnings.some(w => /rm -rf/.test(w)), r.warnings.join("|"));
});
test("new looks load, bad ones fall back", () => {
    const r = config.parse(JSON.stringify({ screens: { toast: "loot", meter: "ring", outline: "spill" }, layout: { monitors: { "*": { sidebar: { look: "slab", arrange: "pile" } }, "DP-3": { sidebar: { arrange: "heap" } } } } }));
    assert.deepEqual([r.config.screens.toast, r.config.screens.meter, r.config.screens.outline], ["loot", "ring", "spill"]);
    assert.equal(layout.profileFor(r.config.layout, "DP-2").sidebar.arrange, "pile");
    assert.ok(r.warnings.some(w => /sidebar.arrange/.test(w)), r.warnings.join("|"));
    const bad = config.parse(JSON.stringify({ screens: { toast: "../x", meter: 3 } }));
    assert.deepEqual([bad.config.screens.toast, bad.config.screens.meter], ["message", "disc"]);
});
test("sidebar looks and cards, bad ones fall back", () => {
    const r = config.parse(JSON.stringify({ layout: { monitors: { "*": { sidebar: { look: "ruler", card: "shiny" } } } } }));
    const s = layout.profileFor(r.config.layout, "DP-2").sidebar;
    assert.equal(s.look, "ruler");
    assert.equal(s.card, "box");
    assert.ok(r.warnings.some(w => /sidebar.card/.test(w)), r.warnings.join("|"));
});
test("settings round trip keeps layout", () => {
    const c = config.parse("{}").config;
    const r = config.withChanges(c, { layout: { preset: "dock", monitors: { "DP-2": { preset: "none" } } } });
    assert.deepEqual(r.warnings, []);
    const back = config.parse(config.serialize(r.config)).config;
    assert.equal(back.layout.preset, "dock");
    assert.equal(back.layout.monitors["DP-2"].preset, "none");
});

test("net rates and hardware probe", () => {
    const a = sys.netDev("h1\nh2\n    lo: 5 0 0 0 0 0 0 0 5 0\n  eth0: 1000 1 0 0 0 0 0 0 500 2\n");
    const b = sys.netDev("h1\nh2\n  eth0: 5000 1 0 0 0 0 0 0 700 2\n wlan0: 10 0 0 0 0 0 0 0 10 0\n");
    assert.deepEqual(Object.keys(a), ["eth0"]);
    const r = sys.netRates(a, b, 2);
    assert.equal(r[0].name, "eth0"); assert.equal(r[0].rx, 2000); assert.equal(r[0].tx, 100);
    assert.equal(r[1].rx, 0);
    assert.equal(sys.human(4200000), "4.2M");
    assert.deepEqual(sys.hwProbe("temp=61\ngpu=34\nnoise\ndisk=999\n"), { temp: 61, gpu: 34, disk: 100, gputemp: -1, ssdtemp: -1, diskused: -1, disksize: -1 });
    assert.equal(Object.values(sys.hwProbe("constructor=5\n")).every(v => v === -1), true);
    assert.deepEqual(sys.coreSamples("cpu  10 0 0 10\ncpu0 4 0 0 6\ncpu1 6 0 0 4\nintr 1\n"), [{ busy: 4, total: 10 }, { busy: 6, total: 10 }]);
    assert.deepEqual(sys.memInfo("MemTotal:  1000 kB\nMemAvailable:   250 kB\n"), { used: 750, total: 1000 });
    assert.deepEqual(sys.memInfo(""), { used: 0, total: 0 });
});
test("cava frames parse and clamp", () => {
    assert.deepEqual(cava.parseFrame("0;500;1000;2000;x;\n".trim(), 1000), [0, 0.5, 1, 1, 0]);
    assert.deepEqual(cava.parseFrame("", 1000), []);
    assert.ok(cava.config(9999, 0).includes("bars = 128"));
    assert.ok(cava.config(9999, 1).includes("framerate = 10"));
});
test("cava ridge: perspective plate, far to near, silent traces lie flat", () => {
    assert.deepEqual(cava.ridge([], 100, 50, 0.5, 0.5).traces, []);
    const r = cava.ridge([[0, 0, 0], [1, 1, 1], [0.5, 0.5, 0.5]], 400, 200, 0.5, 0.45);
    assert.equal(r.plate.length, 4);
    for (const p of r.plate) assert.ok(p[0] >= -0.01 && p[0] <= 400.01 && p[1] >= -0.01 && p[1] <= 200.01);
    assert.ok(r.traces[0].depth >= r.traces[1].depth && r.traces[1].depth >= r.traces[2].depth);
    assert.equal(r.traces[0].age, 0);                                  // newest is farthest (yaw > 0)
    const silent = r.traces.find(t => t.age === 1);
    assert.deepEqual(silent.top, silent.base);
    const loud = r.traces.find(t => t.age === 0);
    assert.ok(loud.top[1][1] < loud.base[1][1] - 1);                    // level rises up the screen
    assert.deepEqual(loud.top[0], loud.base[0]);                       // ends stay on the plate
});

// --- features: idle, night light, DDC, capture, weather, ONI, launcher modes, grouping ---
test("feature defaults + validation", () => {
    const r = config.validate({ idle: { lockAfter: 5, suspendAfter: -1, bogus: 1 }, nightLight: { mode: "on", from: "25:00" }, oni: "x" });
    assert.equal(r.config.idle.lockAfter, 5);
    assert.equal(r.config.idle.suspendAfter, 0);
    assert.equal(r.config.nightLight.mode, "on");
    assert.equal(r.config.nightLight.from, "21:00");
    assert.equal(r.config.oni.provider, "ollama");
    assert.equal(r.warnings.length, 4);
    const w = config.withChanges(r.config, { idle: { screensOffAfter: 3 } });
    assert.equal(w.config.idle.screensOffAfter, 3);
    assert.equal(w.config.idle.lockAfter, 5);
});
test("media sources: names from the page address, playerctld left out, queue lines", () => {
    assert.deepEqual(media.source("Mozilla zen", "https://www.netflix.com/watch/1"), { name: "Netflix", via: "zen" });
    assert.deepEqual(media.source("Spotify", "https://open.spotify.com/track/x"), { name: "Spotify", via: "" });
    assert.deepEqual(media.source("mpv", undefined), { name: "mpv", via: "" });
    assert.equal(media.source("Firefox", "https://netflix.com@evil.example/").name, "evil.example");
    assert.equal(media.source("Firefox", "https://notnetflix.com/").name, "notnetflix.com");
    assert.ok(media.isMirror("org.mpris.MediaPlayer2.playerctld") && !media.isMirror("org.mpris.MediaPlayer2.spotify"));
    assert.deepEqual(media.parseQueue('{"next":[{"title":"A","artist":"B"},{"title":""},{"title":"C","artist":3}]}', 5), [{ title: "A", artist: "B" }, { title: "C", artist: "" }]);
    assert.equal(media.parseQueue("nope", 5), null);
    assert.equal(media.parseQueue('{"next":"x"}', 5), null);
    assert.equal(media.time(3723), "1:02:03");
});
test("idle stages", () => {
    assert.deepEqual(feat.idleStages({ enabled: true, lockAfter: 10, screensOffAfter: 0, suspendAfter: 30 }).map(s => s.action), ["lock", "suspend"]);
    assert.equal(feat.idleStages({ enabled: false, lockAfter: 10 }).length, 0);
});
test("night light argv", () => {
    assert.equal(feat.nightArgs({ mode: "off" }), null);
    assert.deepEqual(feat.nightArgs({ mode: "schedule", temperature: 3500, from: "22:00", to: "06:30" }),
        ["wlsunset", "-t", "3500", "-T", "6500", "-S", "06:30", "-s", "22:00", "-d", "900"]);
    assert.equal(feat.nightArgs({ mode: "on", temperature: 4000 })[0], "wlsunset");
});
test("ddcutil parsing", () => {
    const det = "Display 1\n   I2C bus:  /dev/i2c-5\n   DRM_connector:           card1-DP-2\n   Monitor:   DEL:U2720Q:ABC\n\nDisplay 2\n   I2C bus:  /dev/i2c-7\n   DRM_connector:           card1-HDMI-A-1\n";
    assert.deepEqual(feat.parseDdcDetect(det), { "DP-2": 5, "HDMI-A-1": 7 });
    assert.deepEqual(feat.parseVcp("VCP 10 C 42 100"), { value: 42, max: 100 });
    assert.equal(feat.parseVcp("garbage"), null);
});
test("recorder argv", () => {
    const r = { fps: 60, quality: "high", cursor: true, audio: "system+mic", replaySeconds: 30 };
    const a = feat.recordArgs(r, "DP-2", "/v/x.mp4", "");
    assert.equal(a[a.indexOf("-w") + 1], "DP-2");
    assert.equal(a[a.indexOf("-a") + 1], "default_output|default_input");
    assert.equal(a[a.length - 1], "/v/x.mp4");
    const b = feat.recordArgs(r, "DP-2", "", "/v");
    assert.equal(b[b.indexOf("-r") + 1], "30");
});
test("weather parsing", () => {
    const w = feat.parseWeather(JSON.stringify({ current: { temperature_2m: 3.6, apparent_temperature: 1.2, weather_code: 61, wind_speed_10m: 12, relative_humidity_2m: 80 },
        daily: { time: ["2026-12-08"], temperature_2m_max: [5.4], temperature_2m_min: [-1.2], weather_code: [3] } }));
    assert.equal(w.temp, 4); assert.equal(w.word, "RAIN"); assert.equal(w.days[0].word, "OVERCAST");
    assert.equal(feat.parseWeather("nope"), null);
    assert.equal(feat.parseGeocode(JSON.stringify({ results: [{ latitude: 52.5, longitude: 13.4, name: "Berlin" }] })).name, "Berlin");
    assert.ok(feat.geocodeUrl("a&b=c").indexOf("a%26b%3Dc") > 0);
});
test("ONI requests keep the key out of the body and quote curl config", () => {
    const o = { provider: "anthropic", model: "", endpoint: "", voice: "terse" };
    const req = feat.oniRequest(o, [{ role: "user", content: "hi \"there\"" }]);
    assert.equal(req.url, "https://api.anthropic.com/v1/messages");
    const cfgText = feat.oniCurlConfig(o, req, "sk-SECRET");
    assert.ok(cfgText.indexOf('header = "x-api-key: sk-SECRET"') >= 0);
    assert.ok(req.body.indexOf("SECRET") < 0);
    assert.ok(cfgText.split("\n").every(l => !l || /^[a-z-]+( = (".*"|[0-9]+))?$/.test(l)));
    assert.equal(feat.oniChunk("anthropic", 'data: {"type":"content_block_delta","delta":{"type":"text_delta","text":"Hi"}}').text, "Hi");
    assert.equal(feat.oniChunk("openai", "data: [DONE]").done, true);
    assert.equal(feat.oniChunk("ollama", '{"message":{"content":"x"},"done":false}').text, "x");
    assert.equal(feat.oniChunk("anthropic", '{"type":"error","error":{"message":"bad key"}}').error, "bad key");
});
test("launcher modes", () => {
    assert.equal(launcher.mode("=1+1"), "calc");
    assert.equal(launcher.mode(":party"), "emoji");
    assert.equal(launcher.mode(":party", { emoji: false, windows: true }), "apps");
    assert.equal(launcher.mode(">fire"), "windows");
    assert.equal(launcher.mode("+ buy milk"), "todo");
    assert.ok(launcher.emoji("party", 6).some(e => e.char === "🎉"));
    assert.equal(launcher.windows([{ id: 4, title: "Steam", appId: "steam" }, { id: 5, title: "Zen", appId: "zen" }], "ste", 6)[0].id, 4);
});
test("window layout -> columns, floating last", () => {
    let s = niri.reduce(niri.emptyState(), { WindowsChanged: { windows: [
        { id: 1, workspace_id: 5, layout: { pos_in_scrolling_layout: [2, 1], tile_size: [900, 1000] } },
        { id: 2, workspace_id: 5, layout: { pos_in_scrolling_layout: [1, 2], tile_size: [600, 500] } },
        { id: 3, workspace_id: 5, layout: { pos_in_scrolling_layout: [1, 1], tile_size: [600, 500] } },
        { id: 4, workspace_id: 5, is_floating: true, layout: { pos_in_scrolling_layout: null, tile_size: [300, 300] } },
    ] } });
    let cols = niri.columnsOf(s.windows);
    assert.deepEqual(cols.map(c => c.windows.map(w => w.id)), [[3, 2], [1], [4]]);
    assert.equal(cols[2].floating, true);
    s = niri.reduce(s, { WindowLayoutsChanged: { changes: [[1, { pos_in_scrolling_layout: [1, 1], tile_size: [900, 1000] }], [3, { pos_in_scrolling_layout: [2, 1], tile_size: [600, 500] }]] } });
    cols = niri.columnsOf(s.windows);
    assert.deepEqual(cols.map(c => c.windows.map(w => w.id)), [[1, 2], [3], [4]]);
    assert.equal(s.windows.find(w => w.id === 1).layout.w, 900);
});
test("outputs ordered left to right", () => {
    const r = { Ok: { Outputs: {
        "DP-3": { logical: { x: 4480, y: 0, width: 1080, height: 1920 } },
        "DP-2": { logical: { x: 1920, y: 0, width: 2560, height: 1440 } },
        "HDMI-A-1": { logical: { x: 0, y: 0, width: 1920, height: 1080 } },
        "off": { logical: null },
    } } };
    assert.deepEqual(niri.outputLayout(r).map(o => o.name), ["HDMI-A-1", "DP-2", "DP-3"]);
});
test("faction channels are valid", () => {
    ["CYBERACME", "NUCALORIC", "TRAXUS", "MIDA", "ARACHNE", "SEKIGUCHI"].forEach(c => assert.equal(config.validate({ channel: c }).config.channel, c));
});
test("history grouping", () => {
    const g = feat.groupHistory([{ id: 3, app: "Discord" }, { id: 2, app: "Steam" }, { id: 1, app: "Discord" }]);
    assert.deepEqual(g.map(x => x.app + x.items.length), ["Discord2", "Steam1"]);
});

// --- settings screen text ---
test("settings: every row and every feature setting has plain words, none left over", () => {
    const qml = readFileSync(new URL("../shell/Settings/SettingsPanel.qml", import.meta.url), "utf8");
    const used = new Set([...qml.matchAll(/hid: "([\w.]*\w)"/g)].map(m => m[1]));
    for (const m of qml.matchAll(/tRow\("[^"]*", "(\w+)"/g)) used.add("timings." + m[1]);
    for (const l in r4u.LANGS) used.add("read4u.voice." + l);
    for (const sec of feat.SECTIONS) for (const k in feat.SCHEMA[sec]) {
        used.add(sec + "." + k);
        const f = feat.SCHEMA[sec][k];
        if (f.kind === "choice") for (const c of f.choices) assert.ok(sets.about(sec + "." + k, c), sec + "." + k + " has no words for " + c);
        assert.ok(sets.GROUPS[sec], "no group title for " + sec);
    }
    for (const [w, place] of [["clock", "bar"], ["spectrum", "desktop"]]) for (const o of layout.widgetOptions(w, place)) used.add("widget." + o.key);
    for (const id of used) assert.ok(sets.HELP[id] && sets.HELP[id].help, "no help for " + id);
    for (const id in sets.HELP) assert.ok(used.has(id), "help for a row that is gone: " + id);
    const block = /readonly property var pages: \[([\s\S]*?)\n    \]/.exec(qml)[1];
    assert.deepEqual([...block.matchAll(/\["([^"]+)", "/g)].map(m => m[1]), Object.keys(sets.PAGES));
});
test("settings: every pictured choice has its picture, none left over", () => {
    const dir = new URL("../shell/Settings/pics/", import.meta.url), S = layout.SCREEN_CHOICES;
    const values = { "layout.preset": Object.keys(layout.PRESETS), "layout.style": layout.STYLES, "layout.look": layout.BAR_LOOKS, "layout.plates": layout.PLATES,
        "side.look": layout.SIDEBAR_LOOKS, "side.arrange": layout.SIDEBAR_ARRANGE, "side.card": layout.CARD_LOOKS,
        "dock.shape": layout.DOCK_SHAPES, "dock.look": layout.LOOKS, "dock.cell": layout.DOCK_CELLS, "dock.marker": layout.DOCK_MARKS,
        "screens.frame": S.frame, "screens.outline": S.outline, "screens.wsLook": S.wsLook, "screens.toast": S.toast, "screens.meter": S.meter,
        "launcher.style": feat.SCHEMA.launcher.style.choices, "dashboard.style": feat.SCHEMA.dashboard.style.choices };
    assert.deepEqual(Object.keys(values).sort(), Object.keys(sets.PICS).sort());
    const want = Object.entries(values).flatMap(([h, v]) => v.map(x => sets.pic(h, x).slice(5)));
    assert.deepEqual(readdirSync(dir).sort(), want.sort());
});
test("wallpaper edits: checked, kept on save, and off when they can't show", () => {
    const c = config.validate({ wallpaper: { brightness: -40, contrast: 101, color: "duo", hue: 12.5 } }).config;
    assert.deepEqual([c.wallpaper.brightness, c.wallpaper.contrast, c.wallpaper.color, c.wallpaper.hue], [-40, 0, "duo", 0]);
    assert.equal(config.withChanges(c, { wallpaper: { brightness: 10 } }).config.wallpaper.color, "duo");
    const w = feat.defaults().wallpaper;
    assert.equal(feat.wallpaperEdited(w), false);
    assert.equal(feat.wallpaperEdited({ ...w, color: "grey", strength: 0 }), false);
    assert.equal(feat.wallpaperEdited({ ...w, hue: 5 }), true);
    assert.equal(sets.off("wallpaper.hue", { c }), null);
    assert.equal(sets.off("wallpaper.hue", { c: { ...c, background: false } }).hid, "look.background");
    assert.ok(sets.off("wallpaper.hue", { c, wall: false }));
    assert.ok(sets.off("wallpaper.strength", { c: { ...c, wallpaper: w } }));
});
test("settings: what would do nothing says why, and its fix makes it work", () => {
    const c = config.parse(JSON.stringify({ layout: { preset: "hud" } })).config, p = layout.profileFor(c.layout, "DP-2");
    const x = { c, edges: p.edges, which: "top", edge: p.edges.top, side: p.sidebar, dock: p.dock };
    const o = sets.off("dock.shape", x);
    assert.deepEqual([o.hid, o.value], ["dock.mode", "always"]);
    assert.equal(sets.off("dock.shape", { ...x, dock: { ...p.dock, mode: "always" } }), null);
    assert.equal(sets.off("dock.mode", x), null);
    assert.ok(sets.off("layout.turn", x));
    assert.equal(sets.off("layout.look", x), null);
    assert.equal(sets.off("layout.look", { ...x, which: "left", edge: p.edges.left }).hid, "layout.style");
    assert.equal(sets.off("layout.style", { ...x, which: "left", edge: p.edges.left }), null);
});
test("layout: a setting for all screens clears the screens' own; widget lists stay", () => {
    const l = { preset: "hud", monitors: { "DP-2": { edges: { top: { look: "wire", size: 30 } }, desktop: ["lattice"] } } };
    layout.setAt(l, "*", ["edges", "top", "look"], "plate");
    layout.setAt(l, "*", ["desktop"], ["media"]);
    assert.deepEqual(l.monitors, { "DP-2": { edges: { top: { size: 30 } }, desktop: ["lattice"] }, "*": { edges: { top: { look: "plate" } }, desktop: ["media"] } });
    layout.setAt(l, "DP-2", ["edges", "top", "look"], "ruler");
    assert.equal(l.monitors["DP-2"].edges.top.look, "ruler");
    assert.equal(l.monitors["*"].edges.top.look, "plate");
    // a preset for all screens reaches one that had its own; its widgets wait while a preset brings its own
    l.monitors["DP-2"].preset = "wire";
    layout.pickPreset(l, l.monitors["*"], "*", "pile");
    assert.equal(l.preset, "pile");
    assert.deepEqual(l.monitors["DP-2"], { desktopKept: ["lattice"] });
    layout.pickPreset(l, l.monitors["*"], "*", "hud");
    assert.deepEqual(l.monitors["DP-2"], { desktop: ["lattice"] });
});
test("settings: every widget has a line in the add menus, none left over", () => {
    assert.deepEqual(Object.keys(sets.BAR_WIDGETS).sort(), Object.keys(layout.WIDGETS).sort());
    assert.deepEqual(Object.keys(sets.KIT_WIDGETS).sort(), Object.keys(layout.KIT).sort());
    assert.equal(sets.widgetAbout("clock", false), "The time.");
});

test("settings: values as people read them", () => {
    assert.equal(sets.human("idle.lockAfter", "number", 0), "NEVER");
    assert.equal(sets.human("idle.lockAfter", "number", 15), "15 MIN");
    assert.equal(sets.human("timings.notification", "number", 6000), "6 S");
    assert.equal(sets.human("timings.fast", "number", 130), "130 MS");
    assert.equal(sets.human("timings.speed", "number", 1.25), "1.25×");
    assert.equal(sets.human("screens.corner", "choice", "topRight"), "TOP RIGHT");
    assert.equal(sets.human("record.audio", "choice", "system+mic"), "SYSTEM + MIC");
    assert.equal(sets.human("record.quality", "choice", "very_high"), "VERY HIGH");
    assert.equal(sets.human("look.terminal", "text", ""), "AUTO");
    assert.equal(sets.human("idle.enabled", "bool", false), "OFF");
    assert.equal(sets.about("look.background", true), "The shell draws the wallpaper.");
    assert.equal(sets.about("nope", "x"), "");
});

test("settings: the next value is what an arrow press writes", () => {
    const ch = { kind: "choice", choices: ["off", "on", "schedule"] };
    assert.equal(sets.nextValue(ch, "off", 1), "on");
    assert.equal(sets.nextValue(ch, "off", -1), "schedule");
    assert.equal(sets.nextValue(ch, "schedule", 1), "off");
    const n = { kind: "number", min: 0.25, max: 4, step: 0.05 };
    assert.equal(sets.nextValue(n, 1, 1), 1.05);
    assert.equal(sets.nextValue(n, 4, 1), 4);
    assert.equal(sets.nextValue(n, 0.25, -1), 0.25);
    assert.equal(sets.nextValue({ kind: "bool" }, true, 1), false);
    assert.equal(sets.nextValue({ kind: "text" }, "x", 1), undefined);
});

test("privacy: whitelist names from desktop entries, helper output", () => {
    assert.equal(priv.appName(["/nix/store/abc-firefox-1/bin/firefox", "--name", "%u"]), "firefox");
    assert.equal(priv.appName(["env", "GDK_BACKEND=x11", "/run/current-system/sw/bin/.Discord-wrapped"]), "Discord");
    assert.equal(priv.appName(["/usr/bin/flatpak", "run", "--branch=stable", "--command=spotify", "com.spotify.Client", "%U"]), "com.spotify.Client");
    assert.equal(priv.appName(["sh", "-c", "rm -rf /"]), "sh");
    assert.equal(priv.appName(["a;b"]), "");
    assert.equal(priv.appName([]), "");
    assert.deepEqual(priv.parseList("firefox ACCOUNT\ng++\n\nbad;name\n"), [{ name: "firefox", account: true }, { name: "g++", account: false }]);
    const acc = priv.parseAccounts("# x\nspotify   Spotify links what you play.\nDiscord Discord sees you.\n");
    assert.equal(acc.spotify, "Spotify links what you play.");
    assert.equal(acc.discord, "Discord sees you.");
    assert.equal(priv.accountNote("com.spotify.Client", acc), "Spotify links what you play.");
    assert.equal(priv.accountNote("mpv", acc), "");
});

test("read4u: which setup a command uses, what info and use print", () => {
    assert.deepEqual(r4u.argv("shared", ["use", "my voice"]), ["env", "-u", "READ4U_APP", "r4u", "use", "my voice"]);
    assert.deepEqual(r4u.argv("own", ["sel"]), ["env", "READ4U_APP=mrthn-shl", "r4u", "sel"]);
    assert.equal(config.validate({ read4u: { mode: "own" } }).config.read4u.mode, "own");
    assert.equal(config.validate({ read4u: { mode: "$(x)" } }).config.read4u.mode, "shared");
    const i = r4u.parseInfo('{"version":"0.1.0","app":"","device":"cpu","voices":[{"label":"me","engine":"voxcpm","clone":true}],"builtin":["kokoro:af_heart"],"profiles":{"en":{"live":"me"}},"running":true}');
    assert.deepEqual(i, { version: "0.1.0", app: "", running: true, values: { voice: "me", device: "cpu" },
                          menu: { voices: ["me", "kokoro:af_heart"], langs: [], speeds: false, controls: false } });
    const n = r4u.parseInfo('{"version":"0.1.0","quality":"fast","threads":0,"speed":1.5,"caption":false,"voices":[{"label":"me"}],"builtin":[],"profiles":{"en":{"live":"me"},"de":{"live":"pocket-de"},"ja":{"live":"kokoro:jf_alpha"}},"more":{"ja":{"voices":["kokoro:jf_alpha"],"extra":"ja"}}}');
    assert.deepEqual(n.values, { voice: "me", device: "auto", quality: "fast", threads: 0, speed: 1.5, caption: false, "voice.de": "pocket-de", "voice.ja": "kokoro:jf_alpha" });
    assert.deepEqual(n.menu, { voices: ["me"], langs: [{ lang: "de", voices: ["me"], extra: "" }, { lang: "ja", voices: ["me", "kokoro:jf_alpha"], extra: "ja" }], speeds: true, controls: true });
    assert.equal(r4u.parseInfo(""), null);
    assert.equal(r4u.parseInfo('{"voices":[]}'), null);
    const list = "* kokoro\n  me\n  kokoro:af_bella\n";
    assert.equal(r4u.nextVoice(list, 1), "me");
    assert.equal(r4u.nextVoice(list, -1), "kokoro:af_bella");
    assert.equal(r4u.nextVoice("  a\n  b\n", 1), "a");       // the current voice is not in the list
    assert.equal(r4u.nextVoice("  a\n  b\n", -1), "b");
    assert.equal(r4u.nextVoice("", 1), "");
});
test("read4u: commands the IPC takes, the live view, its media player", () => {
    assert.deepEqual(r4u.command("sel"), { args: ["sel"], isNew: false });
    assert.deepEqual(r4u.command(" speed  1.5 "), { args: ["speed", "1.5"], isNew: true });
    // anything r4u doesn't know it reads out loud, so nothing else gets through
    ["", "hello", "sel x", "speed", "speed fast", "sleep 0", "add ~/secret", "queue", "--app x sel"].forEach(c => assert.equal(r4u.command(c), null, c));
    binds.ACTIONS.filter(a => a.args[0] === "read4u").forEach(a => assert.ok(r4u.command(a.args[1]), a.id));
    const f = r4u.parseFollow('{"speaking":true,"paused":false,"current":"Hi.","i":0,"n":2,"sleep":12,"queue":["a","b"]}');
    assert.deepEqual(f, { speaking: true, paused: false, current: "Hi.", error: "", sleep: 12, waiting: 2 });
    assert.equal(r4u.parseFollow('{"speaking":false,"current":"error: no voice","sleep":null,"queue":[]}').error, "no voice");
    assert.equal(r4u.parseFollow("Loading"), null);
    assert.ok(r4u.isPlayer("shared", "org.mpris.MediaPlayer2.read4u") && !r4u.isPlayer("own", "org.mpris.MediaPlayer2.read4u"));
    assert.ok(r4u.isPlayer("own", "org.mpris.MediaPlayer2.read4u.app_mrthn_shl"));
    assert.ok(media.isReader("org.mpris.MediaPlayer2.read4u.app_x") && !media.isReader("org.mpris.MediaPlayer2.spotify"));
});

test("plates: the widget's own, else the bar's, else the look's", () => {
    const e = { look: "stairs", plates: "auto" };
    assert.equal(layout.platesOf(e, "clock"), "steps");
    assert.equal(layout.platesOf({ look: "stairs", plates: "none" }, "clock"), "none");
    assert.equal(layout.platesOf({ look: "plain", plates: "plugs" }, { id: "clock", plates: "cell" }), "cell");
    assert.equal(layout.platesOf(e, { id: "clock", plates: "auto" }), "steps");
    assert.equal(layout.platesOf({ look: "plain", plates: "auto" }, "clock"), "none");
    // every look with every plate, on a real config
    for (const look of layout.BAR_LOOKS) for (const plates of layout.PLATES) {
        const warns = [], l = layout.validateLayout({ monitors: { "*": { edges: { top: { look, plates } } } } }, w => warns.push(w));
        const t = layout.profileFor(l, "X").edges.top;
        assert.deepEqual([t.look, t.plates, warns.length], [look, plates, 0]);
    }
});
test("side edges: every look loads, widgets lie down by edge, by widget or by nature", () => {
    for (const look of layout.BAR_LOOKS) for (const turn of layout.TURNS) for (const side of ["left", "right"]) {
        const warns = [], l = layout.validateLayout({ monitors: { "*": { edges: { [side]: { style: "bar", look, turn } } } } }, w => warns.push(w));
        const e = layout.profileFor(l, "X").edges[side];
        assert.deepEqual([e.look, e.turn, warns.length], [look, turn, 0]);
    }
    const lies = (turn, w) => layout.liesDown({ turn }, w);
    assert.deepEqual([lies("upright", "clock"), lies("sideways", "clock"), lies("sideways", { id: "clock", turn: "upright" }), lies("upright", { id: "clock", turn: "sideways" }), lies("upright", "heading")],
        [false, true, false, true, true]);
});
test("any widget goes anywhere, each place keeping its own of a shared name", () => {
    const warns = [], ids = [...new Set([...Object.keys(layout.WIDGETS), ...Object.keys(layout.KIT)])];
    for (const id of ids) {
        const l = layout.validateLayout({ monitors: { "*": { edges: { top: { start: [id] } }, sidebar: { widgets: [id] }, desktop: [id] } } }, w => warns.push(w));
        assert.equal(l.monitors["*"].edges.top.start[0], id);
        assert.ok(layout.widgetFile(id) && layout.kitFile(id));
    }
    assert.equal(warns.length, 0);
    assert.deepEqual([layout.widgetFile("media"), layout.kitFile("media"), layout.widgetFile("vault"), layout.kitFile("tray")], ["Media", "MediaCard", "KitPiece", "BarPiece"]);
    for (const place of ["bar", "kit"]) assert.deepEqual(layout.addGroups(place).flatMap(g => g[1]).sort(), ids.slice().sort());
});
test("a widget's options set and clear", () => {
    assert.deepEqual(layout.setOption("clock", "plates", "cell"), { id: "clock", plates: "cell" });
    assert.equal(layout.setOption({ id: "clock", plates: "cell" }, "plates", undefined), "clock");
    for (const [w, place] of [["clock", "bar"], ["spectrum", "side"], ["spectrum", "desktop"], ["holdRing", "bar"], ["clock", "desktop"]]) for (const o of layout.widgetOptions(w, place)) {
        assert.ok(sets.optionLabel(o.key) && sets.optionValue(o.key, undefined, w), o.key);
        const warns = [];
        o.values.forEach(v => { layout.widget(layout.setOption(w, o.key, v), "t", m => warns.push(m), place === "bar" ? layout.ALL_WIDGETS : layout.ALL_KIT); });
        assert.equal(warns.length, 0);
    }
});
test("the settings leave out choices that would change nothing", () => {
    const vals = (w, place, bar, which) => Object.fromEntries([...layout.widgetOptions(w, place, bar, which)].map(o => [o.key, [...o.values]]));
    const top = { look: "tabs", plates: "auto", turn: "upright" };
    // tabs sits its widgets on cells already, and only side bars turn them
    let v = vals("cpu", "bar", top, "top");
    assert.ok(!v.plates.includes("cell") && v.plates.includes("none") && !v.turn && !v.tone.includes("main"));
    assert.deepEqual(vals("cpu", "bar", { look: "plain", turn: "sideways" }, "left").turn, ["upright"]);
    assert.ok(!vals("heading", "bar", { look: "plain", turn: "upright" }, "left").turn);
    assert.ok(!vals("cpu", "bar", layout.PRESETS.dock.dock, "").plates);                    // the dock has no plates
    assert.ok(vals({ id: "cpu", plates: "cell" }, "bar", top, "top").plates.includes("cell"));   // but what is picked stays in sight
    assert.ok(vals("workspaces", "bar", top, "top").look.includes("tabs"));                 // that is a workspace look, not the bar's
    assert.ok(!vals("clock", "desktop").tone.includes("ink") && !vals("spectrum", "desktop").card.includes("bare"));
    assert.ok(!vals("workspaces", "bar", top, "left").turn && !vals("taskbar", "bar", top, "left").look.includes("vault") && vals("taskbar", "bar", top, "top").look.includes("vault"));
    assert.deepEqual(vals("spacer", "desktop"), {});
    assert.ok(!vals("oni", "bar", top, "top").tone.includes("accent") && vals("oni", "bar", top, "top").tone.includes("main"));   // it is accent by itself
    assert.deepEqual([...layout.platesFor("hud", "auto")].includes("solid"), false);
    assert.deepEqual([...layout.platesFor("hud", "solid")].includes("solid"), true);
});
test("sky: moon and sun", () => {
    const day = (y, m, d, h) => Date.UTC(y, m - 1, d, h);
    assert.ok(sky.moon(day(2026, 12, 24, 1)).lit > 0.98);              // full 2026-12-24 01:28 UTC
    assert.ok(sky.moon(day(2026, 12, 9, 1)).lit < 0.02);               // new 2026-12-09 00:52 UTC
    assert.equal(sky.moon(day(2026, 12, 20, 0)).waxing, true);
    const s = sky.sun(day(2026, 12, 22, 12), 52.52, 13.4), near = (a, b) => Math.abs(a - b) < 6 * 60000;   // Berlin 08:15-15:54 CET
    assert.ok(near(s.rise, Date.UTC(2026, 11, 22, 7, 15)) && near(s.set, Date.UTC(2026, 11, 22, 14, 54)), new Date(s.rise) + " " + new Date(s.set));
    assert.equal(sky.sun(day(2026, 12, 22, 12), 78, 15), null);        // polar night
});
test("vault packing: no overlap, inside the grid, biggest first", () => {
    const sizes = [6e6, 2e6, 1.9e6, 9e5, 8e5, 3e5, 2e5, 1e5, 1e5, 1e5, 1e5, 1e5, 1e5, 1e5];
    for (let n = 0; n <= sizes.length; n++) {
        const cells = kit.pack(sizes.slice(0, n), 6, 4), used = new Set();
        for (const c of cells) for (let x = c.x; x < c.x + c.w; x++) for (let y = c.y; y < c.y + c.h; y++) { assert.ok(x < 6 && y < 4 && !used.has(x + "," + y)); used.add(x + "," + y); }
        if (n <= 6) assert.equal(cells.length, n);
    }
});
const dock = load("dock.js");
test("dock shapes: a cell per app, inside the dock, for any count", () => {
    for (const s of layout.DOCK_SHAPES.filter(s => s !== "row" && s !== "names")) for (let n = 0; n <= 14; n++) for (const hover of [-1, 0]) {
        const p = dock.place(s, n, 48, Math.min(2, n - 1), hover, 1, []);
        assert.equal(p.cells.length, n, s + n);
        for (const c of p.cells) if (!c.off) {
            assert.ok([c.x, c.y, c.w, c.h].every(Number.isFinite) && c.x >= -1 && c.x + c.w <= p.w + 1 && c.y >= -1 && (s === "orbit" || c.y + c.h <= p.h + 1), s + " " + n + JSON.stringify(c));
        }
        assert.ok(p.base <= p.h || !n, s);
    }
    // loot cells never overlap
    for (let n = 1; n <= 14; n++) { const c = dock.place("loot", n, 48, -1, -1, 0, []).cells;
        c.forEach((a, i) => c.slice(i + 1).forEach(b => assert.ok(a.x + a.w <= b.x || b.x + b.w <= a.x || a.y + a.h <= b.y || b.y + b.h <= a.y, "loot " + n))); }
});
const todo = load("todo.js"), head = load("heading.js");
test("to-do file round trip", () => {
    const l = todo.parse("one\nx two\n\n  \nthree\u0007 x\n");
    assert.deepEqual(l, [{ done: false, text: "one" }, { done: true, text: "two" }, { done: false, text: "three  x" }]);
    assert.deepEqual(todo.parse(todo.serialize(l)), l);
    assert.deepEqual(todo.add([], "x sneaky\nline"), [{ done: false, text: "sneaky line" }]);
    assert.equal(todo.add(l, "  ").length, 3);
    assert.deepEqual(todo.open(todo.toggle(l, 0)).map(t => t.i), [2]);
});
test("compass marks", () => {
    const now = new Date(2026, 0, 5, 23, 30).getTime(), m = head.marks(now, 800, 8, 60);
    assert.ok(m.some(x => x.text === "01") && !m.some(x => Math.abs(x.x - 400) < 60) && !m.some(x => x.text === "24"));
    assert.equal(head.at(now + 3600000, now, 800, 8), 500);
    assert.equal(head.at(now + 9 * 3600000, now, 800, 8), -1);
});
test("process table: names with brackets, children counted once", () => {
    const line = (pid, name, ppid, ut, rss) => `${pid} (${name}) S ${ppid} 1 1 0 -1 0 0 0 0 0 ${ut} 5 0 0 20 0 1 0 100 9999 ${rss} 0`;
    const a = sys.procTable([line(10, "a) R (b", 1, 100, 256), line(11, "kid", 10, 50, 256)].join("\n"));
    assert.deepEqual(a[10], { ppid: 1, ticks: 105, kb: 1024 });
    const b = sys.procTable([line(10, "a", 1, 300, 256), line(11, "kid", 10, 150, 256)].join("\n"));
    assert.deepEqual(sys.procUse(b, a, 4, [10, 99]), { 10: { kb: 2048, cpu: 75 }, 99: { kb: 0, cpu: 0 } });
});
test("app tones are steady and differ from the main hue", () => {
    const main = { r: 0.5, g: 0.83, b: 0 };
    assert.equal(pal.appTone("steam", main), pal.appTone("steam", main));
    for (const a of ["steam", "zen", "code", "spotify", ""]) assert.ok(pal.isColor(pal.appTone(a, main)));
});

console.log(`ok ${passed} tests`);

