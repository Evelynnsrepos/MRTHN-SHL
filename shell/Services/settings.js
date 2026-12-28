.pragma library
// Plain words for the settings screen: what each setting does, what each choice means, and values the
// way a person reads them ("15 MIN", "NEVER", "TOP RIGHT"). The panel's rows point here by `hid`;
// tests check that every row and every features.js setting has text, and that no text is left over.

// one line per page, by the page's name
var PAGES = {
    "Layout": "A whole ready-made desktop in one click. Start here, then change the parts on the pages below.",
    "Bars": "The bars along the screen edges. Click an edge in the little screen, then change that bar.",
    "Dock": "Your apps as icons along one edge.",
    "Sidebar": "A tall panel of big widgets along one side.",
    "Desktop widgets": "Widgets drawn on the desktop itself, under your windows.",
    "Wallpaper": "The picture behind your windows.",
    "Colors": "The colors of the whole shell.",
    "Motion": "How much and how fast things move.",
    "Windows": "Marks on and around your windows.",
    "Workspaces": "How workspaces are named and shown.",
    "Popups": "Messages from your apps: how they look, where they show and when they hold back.",
    "Volume & light": "The volume and brightness meter, and what the keys can do.",
    "Launcher": "The app launcher (Mod+D) and the dashboard (Mod+S).",
    "Services": "Media, Bluetooth, weather, clipboard history and calendar.",
    "Recording": "Screen recording and instant replay.",
    "Read4U": "Reads highlighted text, the clipboard or whatever you point at out loud.",
    "ONI": "The optional assistant console.",
    "Away": "What happens when you step away, and night light.",
    "Privacy": "While sealed, only your VPN and the apps on this list reach the web."
};

// Settings whose choices have a picture (Settings/pics/<hid>-<value>.png): [narrowest tile, height / width]
var PICS = {
    "layout.preset": [190, 0.5625], "layout.style": [240, 0.156], "layout.look": [240, 0.156], "layout.plates": [240, 0.156],
    "side.look": [104, 1.43], "side.arrange": [104, 1.43], "side.card": [104, 1.43],
    "dock.shape": [240, 0.234], "dock.look": [240, 0.234], "dock.cell": [240, 0.234], "dock.marker": [240, 0.234],
    "screens.frame": [180, 0.5625], "screens.outline": [180, 0.5625], "screens.wsLook": [240, 0.156],
    "screens.toast": [180, 0.5625], "screens.meter": [180, 0.5625], "launcher.style": [180, 0.5625], "dashboard.style": [180, 0.5625]
};
function pic(hid, v) { return PICS[hid] ? "pics/" + hid + "-" + v + ".png" : ""; }

// Would this setting do nothing right now? Then the page leaves it out and says why. null = it works, else
// { why, hid, value, fix }: the setting that brings it back, the value it needs, and the words on that button.
// x: { c: config, edge, which, edges, side, dock } (the bar, sidebar and dock being edited)
function off(hid, x) {
    function no(why, by, value, fix) { return { why: why, hid: by, value: value, fix: fix }; }
    var c = x.c, sec = hid.split(".")[0], key = hid.slice(sec.length + 1), e = x.edge;
    if (sec === "layout" && ["monitor", "preset", "edge", "corners"].indexOf(key) < 0) {
        if (e.style === "none") return key === "style" ? null : no("There is no bar on the " + x.which + " edge.", "layout.style", "bar", "PUT A BAR HERE");
        if (key === "margin" && e.style !== "floating" && e.style !== "islands") return no("Only floating bars and islands have a gap.", "layout.style", "floating", "MAKE IT FLOAT");
        if (key === "turn" && x.which !== "left" && x.which !== "right") return no("Only bars on the left or right turn their widgets.");
        if (key === "opacity" && e.style !== "islands") {
            if (["hud", "lean", "shingle", "cable", "stairs", "plate", "console", "notch", "pixel", "breaking"].indexOf(e.look) >= 0) return no("The " + e.look.toUpperCase() + " look has a fixed opacity.");
            if (e.style === "band") return no("A band is always solid.", "layout.style", "bar", "USE A BAR");
        }
    }
    if (hid === "layout.corners" && x.edges.top.style !== "band" && x.edges.bottom.style !== "band") return no("The squares sit on a top or bottom bar in the BAND style.");
    if (sec === "side" && key !== "mode" && x.side.mode === "off") return no("The sidebar is off.", "side.mode", "pinned", "TURN IT ON");
    if (sec === "dock" && key !== "mode") {
        if (x.dock.mode === "off") return no("The dock is off.", "dock.mode", "always", "TURN IT ON");
        var tall = x.dock.edge === "left" || x.dock.edge === "right";
        if (key === "shape" && tall) return no("The other shapes only work on the top and bottom edges.", "dock.edge", "bottom", "MOVE IT TO THE BOTTOM");
        if ((key === "cell" || key === "marker") && !tall && x.dock.shape !== "row") return no("The " + x.dock.shape.toUpperCase() + " shape draws its own icon tiles.", "dock.shape", "row", "USE A PLAIN ROW");
    }
    if (hid === "look.channel" && c.colors.source === "wallpaper") return no("Your colors come from the wallpaper.", "look.source", "channel", "USE A COLOR SET");
    if (hid === "look.wallpaper" && !c.background && c.colors.source !== "wallpaper") return no("The shell does not draw the wallpaper.", "look.background", true, "DRAW IT");
    if (sec === "wallpaper") {
        if (!c.background) return no("The shell does not draw the wallpaper.", "look.background", true, "DRAW IT");
        if (x.wall === false) return no("There is no wallpaper to edit yet.");
        if (key === "strength" && c.wallpaper.color === "none") return no("No color look is picked.");
    }
    if (hid === "screens.outline" && !c.screens.targets) return no("The focused window is not marked.", "screens.targets", true, "MARK IT");
    if (hid === "screens.breaking" || hid === "timings.breaking" || hid === "timings.glitch") {
        if (c.intensity !== "full") return no("Flashes only run at FULL motion.", "look.intensity", "full", "FULL MOTION");
        if (hid !== "timings.glitch" && !c.timings.glitch) return no("Glitch + flash is off.", "timings.glitch", true, "TURN IT ON");
        if (hid === "timings.breaking" && !c.screens.breaking) return no("The critical band is off.", "screens.breaking", true, "TURN IT ON");
    }
    if (["speed", "fast", "base", "slow", "stagger", "boot", "hud"].map(function (k) { return "timings." + k; }).concat("screens.hud").indexOf(hid) >= 0 && c.intensity === "off") return no("Motion is off.", "look.intensity", "full", "TURN IT ON");
    if (hid === "timings.hud" && !c.screens.hud) return no("The workspace band is off.", "screens.hud", true, "TURN IT ON");
    if ((hid === "screens.meter" || hid === "timings.osd") && c.screens.osd.position === "off") return no("The meter is off.", "screens.osd", "top", "TURN IT ON");
    if (hid === "timings.autohide" && !Object.keys(x.edges).some(function (k) { return x.edges[k].autohide === "hover" && x.edges[k].style !== "none"; }) && x.dock.mode !== "autohide" && x.side.mode !== "slide") return no("No bar, dock or sidebar hides itself.");
    if (sec === "idle" && key !== "enabled" && key !== "lockBeforeSleep" && !c.idle.enabled) return no("Idle actions are off.", "idle.enabled", true, "TURN THEM ON");
    if (hid === "nightLight.temperature" && c.nightLight.mode === "off") return no("Night light is off.", "nightLight.mode", "on", "TURN IT ON");
    if ((hid === "nightLight.from" || hid === "nightLight.to") && c.nightLight.mode !== "schedule") return no("Night light does not follow the clock.", "nightLight.mode", "schedule", "USE A SCHEDULE");
    if (hid === "brightness.step" && !c.brightness.ddc) return no("Monitor brightness is off.", "brightness.ddc", true, "TURN IT ON");
    if (hid === "gameMode.allowCritical" && !c.gameMode.quietFullscreen) return no("Popups are never held back.", "gameMode.quietFullscreen", true, "HOLD THEM BACK");
    if (sec === "weather" && key !== "enabled" && !c.weather.enabled) return no("Weather is off.", "weather.enabled", true, "TURN IT ON");
    if (sec === "oni" && key !== "enabled" && !c.oni.enabled) return no("ONI is off.", "oni.enabled", true, "TURN IT ON");
    if (hid === "oni.keyFile" && c.oni.provider === "ollama") return no("A model on this computer needs no key.");
    if (hid === "record.replaySeconds" && !c.record.replay) return no("Instant replay is off.", "record.replay", true, "TURN IT ON");
    return null;
}

// help: what the setting does. about: one line per value (choices, or "true"/"false" for switches).
// unit: shown after numbers. zero: what 0 means. auto: what an empty value falls back to.
var HELP = {
    // ── look ──
    "look.channel":   { help: "The color set the whole shell is painted in.",
                        about: { RED: "Red on black, yellow highlights.", LIME: "Acid green on black, the default.",
                                 UPLINK: "Blue on deep navy, green highlights.", SIGNAL: "Red on yellow, black text. A light look.",
                                 VOX: "Yellow on pink, black text. A light look.", NEURO: "Violet on black, cyan highlights.",
                                 CYBERACME: "Acid yellow on black, cyan highlights.", NUCALORIC: "Hot pink on black, cream highlights.",
                                 TRAXUS: "Orange on black, steel-blue highlights.", MIDA: "Crimson on black, white highlights.",
                                 ARACHNE: "Purple on black, red highlights.", SEKIGUCHI: "Teal on pale grey, rose highlights. A light look." } },
    "look.intensity": { help: "How much the shell moves.",
                        about: { full: "Every animation, flash and glitch.", calm: "Slower, softer motion. No flashes or glitches.", off: "Nothing moves. Panels just appear." } },
    "look.source":    { help: "Where the shell takes its colors from.",
                        about: { channel: "A ready-made color set (a channel), picked below.", wallpaper: "Picked out of your wallpaper. Changes when the wallpaper does." } },
    "look.main":      { help: "The loud color: lines, highlights, filled blocks.", auto: "from the channel or wallpaper" },
    "look.accent":    { help: "The second color, for whatever is selected or active.", auto: "from the channel or wallpaper" },
    "look.bg":        { help: "The dark field behind everything.", auto: "from the channel or wallpaper" },
    "look.ink":       { help: "The color of ordinary text.", auto: "from the channel or wallpaper" },
    "look.alarm":     { help: "Warnings, refusals and critical messages.", auto: "from the channel or wallpaper" },
    "look.wallpaperDir": { help: "The folder the wallpaper picker shows.", auto: "~/Pictures/Wallpapers" },
    "look.wallpaper": { help: "The picture behind your windows. Click it to pick another.", auto: "no picture" },
    "look.background": { help: "Whether the shell draws the wallpaper at all.",
                        about: { "true": "The shell draws the wallpaper.", "false": "Left to another tool, such as swww or swaybg." } },
    "wallpaper.brightness": { help: "Left dims the wallpaper, right brightens it. Your picture file is never changed.", unit: "%", zero: "as it is" },
    "wallpaper.contrast":   { help: "Left flattens light and dark together, right pulls them apart.", unit: "%", zero: "as it is" },
    "wallpaper.color":      { help: "Repaints the whole wallpaper.",
                              about: { none: "The picture's own colors.", grey: "Black and white.", sepia: "Brown and cream, like an old photo.",
                                       shell: "Your shell's colors, from background through main to text.", duo: "Two inks: your main and accent colors.", negative: "Every color turned into its opposite." } },
    "wallpaper.strength":   { help: "How much of the color look is mixed into the picture.", unit: "%" },
    "wallpaper.saturation": { help: "Left fades the colors out, right makes them stronger.", unit: "%", zero: "as it is" },
    "wallpaper.warmth":     { help: "Left is cooler and bluer, right is warmer and more orange.", unit: "%", zero: "as it is" },
    "wallpaper.hue":        { help: "Turns every color around the color wheel.", unit: "°", zero: "as it is" },
    "wallpaper.reset":      { help: "Puts every edit back, so you see the picture as it is." },
    "look.clipboard": { help: "Keep a history of what you copy, for the clipboard panel.",
                        about: { "true": "The last 50 copied texts are kept in memory, never on disk. Password managers' copies are skipped.", "false": "Nothing you copy is kept." } },
    "look.appTheme":  { help: "Paint other apps (terminal, browser, editors) in the shell's colors.",
                        about: { "true": "Theme files are written for the apps it finds.", "false": "Other apps keep their own colors." } },
    "look.calendar":  { help: "Show your calendar's events in the calendar widgets.",
                        about: { "true": "Read from your desktop calendar (Evolution data). Read only.", "false": "Widgets show dates only." } },
    "look.terminal":  { help: "The terminal the launcher opens terminal apps in.", auto: "the first one found (kitty, foot, alacritty…)" },

    // ── layout ──
    "layout.monitor": { help: "Which screen you are changing.",
                        about: { "*": "Changes reach every screen." } },
    "layout.preset":  { help: "A whole ready-made layout. Picking one starts this screen over; widgets you placed on the desktop stay, or wait until you leave a preset that brings its own.",
                        about: { instrument: "A live map of your windows on top, a thin line of readings at the bottom.",
                                 plate: "A tall solid bar with big blocks for the workspace and clock.",
                                 wire: "A thin line bar with a scrolling ticker in the middle.",
                                 islands: "Separate slanted pills floating over the wallpaper.",
                                 ruler: "A bar with ruler ticks and the clock in the middle.",
                                 console: "A tall bar with a strip of live readings along its top.",
                                 hud: "No full bar: a compass of your day, a timer and a to-do float over your windows.",
                                 tabs: "System pills on the left, workspaces as tabs on the right.",
                                 footer: "A thin strip at the bottom with your shortcut keys.",
                                 lean: "Two halves that tilt inward like a helmet display.",
                                 notch: "A solid bar with the clock dropping out of it on a tab.",
                                 vault: "Open windows as inventory cells, wider when they use more memory.",
                                 pixel: "A solid bar whose edge breaks up into blocks as the CPU works.",
                                 breaking: "A running headline: song, messages, next event.",
                                 shingle: "Slanted plates that overlap, the active one on top.",
                                 cable: "One wire across the screen that every widget plugs into.",
                                 stairs: "Blocks that step down along the edge, one per widget.",
                                 type: "The workspace name, huge and cropped, with widgets on the letters.",
                                 helmet: "Your health, party, tools and messages float over your windows like a helmet display.",
                                 pile: "A desktop heaped with tilted cards over a big globe, with a dock and no bar.",
                                 cinema: "Big pieces from the intro film overlapping each other, with the oversized type bar.",
                                 frame: "Bands on all four edges with corner squares, the original look.",
                                 bar: "A classic bar on top and a task bar at the bottom.",
                                 dock: "Floating blocks on top and an app dock at the bottom.",
                                 sidebar: "The frame bands plus a pinned panel of big widgets on the right.",
                                 vertical: "One bar down the left edge.",
                                 none: "No bars at all." } },
    "layout.corners": { help: "Small registration squares in the screen corners.",
                        about: { "true": "Squares in all four corners.", "false": "Clean corners." } },
    "layout.edge":    { help: "Click an edge to change its bar. Filled edges have one." },
    "layout.style":   { help: "How this edge's bar is drawn.",
                        about: { none: "No bar on this edge.", band: "A solid band flush with the screen edge.", bar: "A plain bar.",
                                 floating: "A bar that floats off the edge with a gap.", islands: "Separate blocks, one per group of widgets." } },
    "layout.look":    { help: "How this bar is drawn.",
                        about: { plain: "Just the bar style above.", plate: "Solid, with a heavy rule and widgets on label plates.", wire: "A thin line with a square at each end.",
                                 slant: "Each group of widgets on a slanted pill.", ruler: "Ruler ticks along the inner edge.", console: "A strip of live readings along the top.",
                                 hud: "Nothing behind the widgets but a dark plate each.", tabs: "Dark, with each widget on a grey cell.",
                                 footer: "Thin and dark with a line on top.", lean: "Both ends tilt inward like a helmet display.",
                                 notch: "Solid color; the middle widgets hang out of it on a tab.", vault: "Tall and dark; the task bar turns into inventory cells.",
                                 pixel: "Solid color with an edge of blocks that grows with CPU load.", breaking: "A running headline between the two ends.",
                                 shingle: "Every widget on a slanted plate that overlaps the next.", cable: "A wire with every widget plugged into it.",
                                 stairs: "Every widget on its own step, each lower than the last.", type: "The workspace name behind the widgets, bigger than the bar." } },
    "layout.plates":  { help: "What each widget sits on. Works with every look, and a widget can have its own (click it below).",
                        about: { auto: "The plates the look was drawn with.", none: "Nothing; widgets sit straight on the bar.", cell: "A grey cell each.",
                                 solid: "A solid dark plate each.", shingle: "Slanted plates that overlap.", steps: "Blocks that get lower one by one.", plugs: "A stem and a dot, as if plugged into a wire." } },
    "layout.move":    { help: "Puts this bar, with its look and widgets, on another edge. A bar already there trades places." },
    "layout.turn":    { help: "How widgets sit on a left or right bar. The bar's look turns with it either way.",
                        about: { upright: "Upright and narrow, one under the other.", sideways: "Turned a quarter, as on a top bar tipped over." } },
    "layout.size":    { help: "How thick this edge's bar is.", unit: "px" },
    "layout.margin":  { help: "Gap between the bar and the screen edge.", unit: "px" },
    "layout.opacity": { help: "How solid the bar is. 1 is fully solid, 0 is see-through." },
    "layout.autohide": { help: "Whether this bar hides when you are not using it.",
                        about: { off: "Always shown.", hover: "Hidden until the pointer reaches the edge." } },
    "layout.start":   { help: "Widgets at the start of the bar (left, or top on a side edge). Click one for its look, to move or remove it; + ADD opens all of them." },
    "layout.center":  { help: "Widgets in the middle of the bar. Click one for its look, to move or remove it; + ADD opens all of them." },
    "layout.end":     { help: "Widgets at the end of the bar (right, or bottom on a side edge). Click one for its look, to move or remove it; + ADD opens all of them." },

    // ── sidebar + dock ──
    "side.mode":      { help: "A tall panel of big widgets along one side.",
                        about: { off: "No sidebar.", pinned: "Always there; windows make room for it.", slide: "Slides in when the pointer touches that edge." } },
    "side.side":      { help: "Which side the sidebar sits on." },
    "side.width":     { help: "How wide the sidebar is.", unit: "px" },
    "side.look":      { help: "How the sidebar panel itself is drawn. The bar looks, so it can match the bars or not.",
                        about: { plain: "A dark panel with a thin line on the inside.", plate: "Solid, with a heavy rule on the inside.", wire: "No panel, just a thin line with a square at each end.",
                                 ruler: "Ruler ticks down the inside edge.", console: "Solid, with a line of readings across the top.", slab: "A flat panel in the main color with arrows to push it away." } },
    "side.arrange":   { help: "How the widgets sit in the sidebar.",
                        about: { column: "One under the other.", pile: "Cards overlap a little crooked; the one you touch comes forward.", tabs: "One at a time, with their names as tabs down the side." } },
    "side.card":      { help: "How each widget's card in the sidebar is drawn.",
                        about: { box: "A framed box.", ticks: "Open, with corner ticks and a rule under the title.", plate: "Solid, with a heavy rule and two corners cut.", bare: "No card, the widgets float on the panel." } },
    "side.widgets":   { help: "The big widgets in the sidebar, top to bottom. Click one to move or remove it; + ADD opens all of them." },
    "dock.mode":      { help: "Your apps along a screen edge.",
                        about: { off: "No dock.", always: "Always shown.", autohide: "Hidden until the pointer reaches its edge." } },
    "dock.edge":      { help: "Which screen edge the dock sits on." },
    "dock.iconSize":  { help: "How big the dock's icons are.", unit: "px" },
    "dock.running":   { help: "Show open apps in the dock too, not just pinned ones.",
                        about: { "true": "Open apps get an icon until they close.", "false": "Pinned apps only." } },
    "dock.launcher":  { help: "A button at the end of the dock that opens the launcher. In the orbit shape it is the last stop: scroll over the dock to turn to it.",
                        about: { "true": "Button shown.", "false": "No button." } },
    "dock.pinned":    { help: "Apps that always have an icon. Click one to move or remove it." },
    "dock.shape":     { help: "How the icons are laid out. Shapes other than ROW work on the top and bottom edges; the look below draws behind them.",
                        about: { row: "One plain row.", ability: "Wide tiles, the app in use widest, window counts below.", loot: "Two rows of cells in mixed sizes; icons jump out of theirs.",
                                 strip: "Tall panels; the app in use stands up over your windows.", nodes: "Squares on a fat band that lights up with your open apps.",
                                 orbit: "A ring rising out of the edge over your windows; scroll turns it.", shuffle: "Slanted cards on top of each other, like a hand of cards.",
                                 names: "Only names, no icons: open apps solid, the rest outlined.", stubs: "Tickets; one with new messages is torn off.",
                                 checker: "Icons on a checker floor.", pile: "Name plates piled over your windows, spreading out when touched." } },
    "dock.tone":      { help: "Which colors the icons' plates take.",
                        about: { auto: "The colors the shape was drawn in.", app: "A color of its own for every app.", main: "Your main color.", accent: "Your accent color.", grey: "Grey." } },
    "dock.align":     { help: "Where the dock sits along its edge.",
                        about: { start: "At the start: left, or top on a side edge.", center: "In the middle.", end: "At the end: right, or bottom on a side edge." } },
    "dock.look":      { help: "How the dock itself is drawn. The same looks as the bars, so they can match or not.",
                        about: { plain: "A dark box with a thin outline.", plate: "Solid, with a heavy rule on the side facing the screen.", wire: "No box, just a thin line with a square at each end.",
                                 slant: "A slanted box, with slanted icon cells.", ruler: "Ruler ticks along the side facing the screen.", console: "Solid, with a strip of readings: apps, open apps, screen." } },
    "dock.cell":      { help: "What is drawn behind each icon.",
                        about: { box: "A square with a thin outline, lit when the app has focus.", ticks: "Just the four corners.", plate: "A solid plate with one corner cut, filled when the app has focus.",
                                 ring: "A circle.", bare: "Nothing, just the icon." } },
    "dock.marker":    { help: "How the dock shows that an app is open.",
                        about: { bar: "A short bar; longer when it has more than one window.", dot: "A dot.", tick: "A small tick.", count: "The number of open windows." } },
    "dock.hover":     { help: "What an icon does when the pointer is on it.",
                        about: { none: "Stays put.", grow: "Grows out from the edge.", lift: "Lifts off the edge." } },
    "dock.start":     { help: "Bar widgets before the icons, like a clock or the workspaces. Click one for its look, to move or remove it; + ADD opens all of them." },
    "dock.end":       { help: "Bar widgets after the icons and the launcher button. Click one for its look, to move or remove it; + ADD opens all of them." },

    // ── one widget's own options (its chip's menu) ──
    "widget.look":    { help: "Its own look, whatever the bar has." },
    "widget.plates":  { help: "What it sits on, whatever the bar has." },
    "widget.turn":    { help: "How it sits on a left or right bar.",
                        about: { upright: "Upright.", sideways: "Turned a quarter." } },
    "widget.style":   { help: "Which version of the widget." },
    "widget.tone":    { help: "Which of your colors it is drawn in.",
                        about: { main: "Your main color.", accent: "Your accent color.", ink: "Your text color.", alarm: "Your alarm color." } },
    "widget.card":    { help: "The card behind it.",
                        about: { box: "A framed dark card.", ticks: "See-through with corner ticks.", plate: "Solid, with two corners cut.", bare: "No card at all." } },
    "widget.tilt":    { help: "Leans it to one side, in degrees." },
    "widget.layer":   { help: "Whether it lies under your windows or floats over them.",
                        about: { windows: "Floats over every window; clicks go through it. Keep it under the windows to click it." } },

    // ── desktop ──
    "desk.widgets":   { help: "Big widgets drawn on the desktop under your windows. Click one to move or remove it; + ADD opens all of them." },
    "desk.move":      { help: "Turn on to drag desktop widgets into place. Settings closes while you do.",
                        about: { "true": "Desktop widgets can be dragged.", "false": "Desktop widgets stay put." } },

    // ── timings ──
    "timings.speed":  { help: "Multiplies every animation's speed. 2 is twice as fast, 0.5 is half.", unit: "×" },
    "timings.fast":   { help: "Length of the quickest moves: cuts, flashes, small slides.", unit: "ms" },
    "timings.base":   { help: "Length of ordinary moves: blocks and rows sliding in.", unit: "ms" },
    "timings.slow":   { help: "Length of big moves: whole panels opening and closing.", unit: "ms" },
    "timings.stagger": { help: "Delay between items in a list arriving one after another.", unit: "ms" },
    "timings.glitch": { help: "Short glitch and flash hits on hard cuts. Only at FULL motion.",
                        about: { "true": "Glitches and flashes on.", "false": "Clean cuts, no flashes." } },
    "timings.boot":   { help: "The start-up sequence when the shell starts.",
                        about: { always: "Every time the shell starts.", once: "Once per login.", never: "Skipped." } },
    "timings.notification": { help: "How long a notification popup stays up.", unit: "ms" },
    "timings.osd":    { help: "How long the volume and brightness meter stays up.", unit: "ms" },
    "timings.hud":    { help: "How long the band with the workspace name stays up after switching.", unit: "ms" },
    "timings.breaking": { help: "How long the full-screen band for a critical message runs.", unit: "ms" },
    "timings.autohide": { help: "How long a hidden bar waits before hiding again after the pointer leaves.", unit: "ms" },

    // ── screens ──
    "screens.corner": { help: "Which corner notification popups appear in." },
    "screens.max":    { help: "Most popups on screen at once. Older ones go to the history." },
    "screens.osd":    { help: "Where the volume and brightness meter shows.",
                        about: { top: "Top of the screen.", bottom: "Bottom of the screen.", off: "Never shown." } },
    "screens.hud":    { help: "A band with the workspace name sweeps across when you switch.",
                        about: { "true": "Shown on every switch.", "false": "Switch silently." } },
    "screens.breaking": { help: "Critical messages take over the screen for a moment with a big band.",
                        about: { "true": "Critical messages flood the screen.", "false": "They show as a normal popup only." } },
    "screens.targets": { help: "Brackets around the focused window.",
                        about: { "true": "The focused window gets corner brackets and a tag.", "false": "No brackets." } },
    "screens.veil":   { help: "A halftone dot screen over the windows you are not using.",
                        about: { "true": "Other windows are dimmed with dots.", "false": "All windows look the same." } },
    "screens.rail":   { help: "Big live numbers with two-minute traces while the overview is open.",
                        about: { "true": "Shown in the overview.", "false": "Not shown." } },
    "screens.wsLabels": { help: "How workspace names are written.",
                        about: { name: "Its name, like WORK // 03.", number: "Just the number.", chinese: "Chinese numerals, like 三号区.", japanese: "Japanese district style, like 第三区画.", marathon: "Name with a district mark, like WORK // 三区." } },
    "screens.frame":  { help: "Marks drawn in the gap around your windows. They never cover a window.",
                        about: { none: "No marks.", corners: "Corner brackets.", ticks: "Ruler ticks along the edges.", outline: "A thin outline.",
                                 crosshair: "Crosshairs at the middle of each edge.", letterbox: "Rules top and bottom with the screen's name and size, and the focused window's title as a subtitle on the bottom rule.",
                                 ruler: "Measured edges with tick marks; the focused window is marked on them and each corner shows a reading (workspace, clock, system, network).",
                                 lattice: "Plus marks around the screen edge with live readings, and a red ticker along the bottom.",
                                 chassis: "A heavy stepped frame with the workspace on a top tab and a meter arc in each corner (CPU, volume, RAM, network)." } },
    "screens.outline": { help: "How the focused window is marked.",
                        about: { brackets: "Corner brackets on the focused window.", reticle: "A dashed target frame with a crosshair, and a leader line to the name plate beside the window.",
                                 cable: "A thin outline with wires running from the top bar down to the name plate.", stepped: "Pixel-stepped corners with a slanted name tab and a dither strip underneath.",
                                 ledger: "A heavy rule down the left side with the app's name written sideways.",
                                 titlecard: "The app's name set big, half outside the window, with a square on each corner.", spill: "A tilted color plate slips out from behind the window, with a crooked name tag.",
                                 pixel: "The side of the window crumbles into blocks.", crossed: "The window's edges run on across the whole screen, with a label that gives its size." } },
    "screens.toast":  { help: "How a popup message is drawn. They all have the same buttons and clicks.",
                        about: { message: "A framed card with a fuse.", loot: "One line each in the app's own color, older ones stacked further in.", briefing: "A flat card in the opposite color, with a line to the window it came from.",
                                 stub: "A torn ticket with a big headline.", headline: "The headline fills the screen behind your windows, with a small line in the corner." } },
    "screens.meter":  { help: "What the volume, microphone and brightness meter looks like.",
                        about: { disc: "A black disc with ticks around it.", ammo: "A counter that leans in from the corner.", checker: "Checkered squares that fill up.",
                                 ring: "Half a ring on the right screen edge. It ignores the top or bottom choice.", crop: "A number too big for its frame, with a bar under it." } },
    "screens.wsLook": { help: "How workspaces show in the bar and when you switch.",
                        about: { band: "Numbered boxes in the bar; a strip slides across the screen when you switch.", trajectory: "A dotted flight path with your workspace as a point on it.",
                                 ring: "A small ring split into workspaces; the big ring flashes on switch.", wall: "Workspace names as a wall of words, the current one lit.",
                                 stack: "Slanted tabs stacked like cards.",
                                 tabs: "Menu tabs with a count of windows.", shingle: "Big slanted plates that overlap, the current one on top." } },

    // ── system (features.js) ──
    "idle.enabled":         { help: "Lock, turn off screens and sleep on their own when you step away.",
                              about: { "true": "The timers below are active.", "false": "Nothing happens when you are away." } },
    "idle.lockAfter":       { label: "Lock after", help: "Minutes without input before the screen locks.", unit: "min", zero: "never" },
    "idle.screensOffAfter": { label: "Screens off after", help: "Minutes without input before the screens go dark.", unit: "min", zero: "never" },
    "idle.suspendAfter":    { label: "Sleep after", help: "Minutes without input before the computer goes to sleep.", unit: "min", zero: "never" },
    "idle.lockBeforeSleep": { help: "Lock the screen before the computer sleeps, however it got there.",
                              about: { "true": "You need your password after waking.", "false": "Wakes straight to the desktop." } },
    "idle.awakeMedia":      { help: "Do not lock or sleep while sound or video is playing.",
                              about: { "true": "Playing media keeps the screen on.", "false": "Timers run even during a video." } },
    "idle.awakeFullscreen": { help: "Do not lock or sleep while a window is fullscreen.",
                              about: { "true": "Fullscreen games and videos keep the screen on.", "false": "Timers run even in fullscreen." } },
    "nightLight.mode":      { help: "Warm, less blue light on your screens.",
                              about: { off: "Normal colors.", on: "Warm all day.", schedule: "Warm between the two times below." } },
    "nightLight.temperature": { label: "Warmth", help: "How warm night light is. Lower is warmer and more orange.", unit: "K" },
    "nightLight.from":      { help: "When night light starts, as HH:MM.", auto: "21:00" },
    "nightLight.to":        { help: "When night light ends, as HH:MM.", auto: "07:00" },
    "brightness.ddc":       { help: "Change external monitors' brightness over the cable (needs ddcutil and i2c access).",
                              about: { "true": "Brightness keys and the widget reach external monitors.", "false": "Only laptop screens." } },
    "brightness.step":      { label: "Brightness step", help: "How much one brightness key press changes.", unit: "%" },
    "gameMode.quietFullscreen": { help: "Hold back notification popups while a window is fullscreen.",
                              about: { "true": "Popups wait in the history until you leave fullscreen.", "false": "Popups show over fullscreen windows." } },
    "gameMode.allowCritical": { help: "Let critical messages through even when popups are held back.",
                              about: { "true": "Critical messages still show.", "false": "Everything waits." } },

    // ── services ──
    "audio.maxVolume":      { label: "Max volume", help: "How loud the volume keys and slider can go. Above 100 can distort.", unit: "%" },
    "audio.showApps":       { help: "Show a volume slider for each app in the mixer.",
                              about: { "true": "One slider per app playing sound.", "false": "Output and input only." } },
    "media.oneAtATime":     { help: "What happens to the rest when you start something, like Netflix while Spotify plays.",
                              about: { "true": "Starting one source pauses the others.", "false": "Sources play over each other." } },
    "media.spotifyQueue":   { help: "Show Spotify's next songs in the visualizer's card. Needs the mrthn-queue Spicetify extension.",
                              about: { "true": "Spotify's extension reports its queue to the shell, on this computer only.", "false": "No queue, nothing listens." } },
    "bluetooth.scanSeconds": { label: "Scan time", help: "How long a search for new Bluetooth devices runs.", unit: "s" },
    "bluetooth.showUnnamed": { help: "List devices that send no name.",
                              about: { "true": "Unnamed devices show by their address.", "false": "Only named devices." } },
    "launcher.style":       { help: "How the app launcher looks when it opens.",
                              about: { docket: "A giant query over slanted result cards. Desktop stays in view.", reticle: "A targeting ring in the middle, results as targets on it.",
                                       ticket: "A paper manifest down the left side, results as ticket stubs.", band: "One wide color band across the middle, results as tiles.", flood: "The original: color floods the whole screen." } },
    "dashboard.style":      { help: "How the dashboard (Mod+S) looks when it opens.",
                              about: { hub: "A clock core in a turning ring, wired to big panels on both sides; live readings on leader lines under it.", trajectory: "A huge clock and your day as one line across the screen: solid behind you, dotted ahead, events as targets on it.", flood: "The screen floods your main color: a giant black clock, the weekday as a tilted word wall, black plates on top." } },
    "settingsPanel.mode":   { help: "Where this settings window sits.",
                              about: { right: "A panel on the right; the desktop stays in view.", left: "A panel on the left; the desktop stays in view.", wide: "Big, over the desktop. It turns see-through for a moment after a change." } },
    "launcher.emoji":       { help: "Type : in the launcher to search emoji.",
                              about: { "true": ": switches to emoji.", "false": ": is just a character." } },
    "launcher.windows":     { help: "Type > in the launcher to search open windows.",
                              about: { "true": "> switches to open windows.", "false": "> is just a character." } },
    "notifs.group":         { help: "Group the notification history by app.",
                              about: { "true": "One block per app.", "false": "One list, newest first." } },
    "weather.enabled":      { help: "Fetch the weather from open-meteo.com for the weather widget.",
                              about: { "true": "Your place name is sent to open-meteo.com.", "false": "Nothing is fetched." } },
    "weather.place":        { help: "Town or city for the weather, as you would search it.", auto: "not set; weather stays empty" },
    "weather.units":        { help: "Units for the weather.",
                              about: { metric: "°C and km/h.", imperial: "°F and mph." } },
    "weather.refreshMin":   { label: "Refresh every", help: "How often the weather is fetched again.", unit: "min" },

    // ── capture ──
    "record.dir":           { help: "Where recordings and replays are saved.", auto: "~/Videos/MRTHN" },
    "record.fps":           { help: "Frames per second in recordings.", unit: "fps" },
    "record.audio":         { help: "What sound goes into recordings.",
                              about: { none: "Silent.", system: "What you hear.", "system+mic": "What you hear plus your microphone." } },
    "record.quality":       { help: "Picture quality. Higher means bigger files.",
                              about: { medium: "Small files.", high: "Good for most uses.", very_high: "Large files.", ultra: "Largest files, near lossless." } },
    "record.replay":        { help: "Keep the last moments in memory so you can save them after they happen.",
                              about: { "true": "Always recording to memory; save with the replay key.", "false": "Only records when you start it." } },
    "record.replaySeconds": { label: "Replay length", help: "How far back a saved replay reaches.", unit: "s" },
    "record.cursor":        { help: "Draw the mouse pointer in recordings.",
                              about: { "true": "Pointer visible.", "false": "Pointer hidden." } },

    // ── oni ──
    "oni.enabled":          { help: "The ONI console, a chat with a language model.",
                              about: { "true": "The ONI button and keybind open it.", "false": "ONI is off and never connects." } },
    "oni.provider":         { help: "Which service ONI talks to.",
                              about: { ollama: "A model running on this computer. Nothing leaves it.",
                                       anthropic: "Anthropic's API. Your messages are sent there.", openai: "OpenAI's API. Your messages are sent there." } },
    "oni.model":            { help: "Which model to ask.", auto: "the provider's default" },
    "oni.endpoint":         { help: "The address ONI sends requests to.", auto: "the provider's default" },
    "oni.keyFile":          { help: "A file holding your API key. The key itself is never shown here.", auto: "~/.config/mrthn-shl/oni.key" },
    "privacy.sealed":       { help: "Seal now: everything goes through the VPN only, and only the apps below may use it. Asks for your password.",
                              about: { "true": "Sealed. Red outline, no wallpaper.", "false": "Open. Every app reaches the web as usual." } },
    "privacy.apps":         { help: "Apps that may reach the web while sealed. Click one to remove it, + to add an installed app. Red ones need an account and ask once more." },
    "read4u.status":        { help: "The screen reader behind the READ chip and the read-aloud binds. It is a program of its own.",
                              about: { missing: "Not installed. Get it from github.com/Evelynnsrepos/Reed4U.", old: "Installed, but too old for this page. Update it from github.com/Evelynnsrepos/Reed4U." } },
    "read4u.mode":          { help: "Whose voices and settings the shell reads with. Binds you gave r4u yourself in your niri config are not affected.",
                              about: { shared: "The voices and settings you chose in Read4U, the same as everywhere else.", own: "Voices, settings and a reader of its own; your usual Read4U setup stays as it is." } },
    "read4u.voice":         { help: "Who reads when you press a read-aloud key or the READ chip. Scrolling on the chip switches it too." },
    "read4u.device":        { help: "Which part of the computer the voices run on.",
                              about: { auto: "The graphics card when there is one that works, else the processor.", gpu: "The graphics card. Fastest.", cpu: "The processor. Keeps the graphics card free for games." } },
    "read4u.quality":       { help: "How much time a voice may take to sound better. A change stops what is being read, and the voice loads again.",
                              about: { auto: "Balanced for the hotkeys, best for audiobooks.", best: "The best sound, however long it takes.", balanced: "Good sound without a long wait.", fast: "Starts soonest and sounds plainer." } },
    "read4u.threads":       { help: "How many processor threads the voices may use. Fewer leave more for games. A change stops what is being read, and the voice loads again.", zero: "automatic" },
    "read4u.speed":         { help: "How fast it reads. Changes at once, also in the middle of a sentence. Audiobooks stay at normal speed.", unit: "×" },
    "read4u.caption":       { help: "A strip on the screen with the sentence being read.",
                              about: { "true": "Shows while a read-aloud key reads.", "false": "Hidden." } },
    "read4u.sleep":         { help: "Pauses the reading after a while; resume goes on from there. Works while something is being read." },
    "read4u.queue":         { help: "Texts waiting to be read after this one. Give 'Read selection next' a key to add some." },
    "read4u.orca":          { help: "Offers Read4U's voices to Orca, the screen reader for the whole desktop. Log out and in after a change.",
                              about: { "true": "Pick read4u in Orca's voice settings.", "false": "Orca doesn't see them." } },
    "read4u.setup":         { help: "Clone your voice, choose the audiobook voices, the text size and font, the reading focus, and what to skip. Settings closes when it opens." },
    "oni.voice":            { help: "How ONI answers.",
                              about: { terse: "Short, clipped answers.", plain: "Ordinary sentences.", verbose: "Long, detailed answers." } }
};

// one row per other language Read4U reads (read4u.js LANGS)
["de", "es", "fr", "it", "pt", "hi", "ja", "zh"].forEach(function (l) { HELP["read4u.voice." + l] = { help: "Who reads text in this language. Read4U notices the language by itself." }; });

// Group titles for the features.js pages
var GROUPS = { wallpaper: "Edit the wallpaper", idle: "Idle", nightLight: "Night light", brightness: "Brightness", gameMode: "Fullscreen quiet",
               audio: "Sound", media: "Media", bluetooth: "Bluetooth", launcher: "Launcher", dashboard: "Dashboard", settingsPanel: "Settings window", notifs: "Notifications", weather: "Weather",
               record: "Recording", oni: "ONI", read4u: "Read4U" };

function help(hid) { return HELP[hid] || { help: "" }; }

// "topRight" -> "TOP RIGHT", "very_high" -> "VERY HIGH", "system+mic" -> "SYSTEM + MIC"
function words(s) {
    return String(s).replace(/([a-z])([A-Z])/g, "$1 $2").replace(/_/g, " ").replace(/\+/g, " + ").toUpperCase();
}
function number(v, unit) {
    var n = Math.round(v * 100) / 100;
    if (unit === "ms" && n >= 1000) return String(Math.round(n / 100) / 10) + " S";
    if (unit === "×") return n + "×";
    return unit ? n + " " + unit.toUpperCase() : String(n);
}
// a value as the panel shows it
function human(hid, kind, v) {
    var h = help(hid);
    if (kind === "bool") return v ? "ON" : "OFF";
    if (kind === "number") return v === 0 && h.zero ? h.zero.toUpperCase() : number(v, h.unit);
    if (v === "" || v === undefined || v === null) return "AUTO";
    if (kind === "choice") return words(v);
    return String(v);
}
// what one value means, or ""
function about(hid, v) {
    var a = help(hid).about;
    return a && a[String(v)] !== undefined ? a[String(v)] : "";
}
// a widget option's name and value in its menu
function optionLabel(key) { return { look: "LOOK", plates: "PLATE", turn: "ON THE SIDES", style: "STYLE", tone: "COLOR", card: "CARD", tilt: "TILT", layer: "LAYER" }[key]; }
function optionValue(key, v, w) {
    if (v !== undefined && v !== "") return key === "tilt" ? v + "°" : key === "layer" ? "OVER WINDOWS" : words(v);
    if (key === "style") { var id = typeof w === "string" ? w : w.id; return id === "graph" ? "CPU" : id === "spectrum" ? "BARS" : "THE FIRST"; }
    return { look: "THE BAR'S", plates: "THE BAR'S", turn: "THE BAR'S", tone: "ITS OWN", card: "USUAL", tilt: "STRAIGHT", layer: "UNDER WINDOWS" }[key];
}
function optionAbout(key, v, w) {
    var id = typeof w === "string" ? w : w.id;
    return key === "look" ? about(id === "workspaces" ? "screens.wsLook" : "layout.look", v) : key === "plates" ? about("layout.plates", v) : about("widget." + key, v);
}
// The value one ←/→ press (dir -1/+1) gives; undefined where arrows do nothing. The panel uses this
// both to change a value and to show what the next press will do, so the preview can't drift.
function nextValue(row, v, dir) {
    if (row.kind === "bool") return !v;
    if (row.kind === "choice") {
        var i = row.choices.indexOf(v);
        return row.choices[(i + dir + row.choices.length) % row.choices.length];
    }
    if (row.kind === "number") return Math.round(Math.max(row.min, Math.min(row.max, v + dir * row.step)) * 1000) / 1000;
    return undefined;
}

// One line per widget for the "add a widget" menus: bar widgets (layout.js WIDGETS), then the big
// sidebar/desktop ones (layout.js KIT). Tests check every widget has a line and no line is left over.
var BAR_WIDGETS = {
    workspaces: "Your workspaces; click one to go there.", workspaceName: "The name of the workspace you are on.",
    windowTitle: "The title of the focused window.", taskbar: "An icon for every open window; click to focus it.",
    launcher: "A button that opens the app launcher.", media: "What is playing, with play and pause.",
    clock: "The time.", date: "Today's date.", tray: "Tray icons from apps that have them.",
    volume: "Volume level; scroll to change it, click to mute.", mic: "Microphone on or off; click to mute.",
    network: "Wi-Fi or wired link and its strength.", bluetooth: "Bluetooth on or off and what is linked.",
    battery: "Battery level on laptops.", keyboard: "The keyboard layout; click to switch.",
    cpu: "Processor load.", ram: "Memory in use.", notifications: "How many messages are waiting; click for the history.",
    dnd: "Do not disturb on or off.", dashboard: "Opens the dashboard (Mod+S).", settings: "Opens these settings.",
    keys: "Opens the keybind editor.", calendar: "Today's date; click for the month.", idleInhibit: "Keeps the screen awake while on.",
    clipboard: "Opens the clipboard history.", screenshot: "Takes a screenshot of an area.", power: "Opens the power menu.",
    codes: "Status codes: shell, monitor, refresh rate.", counts: "How many workspaces and windows there are.",
    label: "A fixed line of your own text.", marquee: "A running band of your own text.",
    visualizer: "A small audio visualizer for what is playing.", telemetry: "CPU, GPU and temperature in one line.",
    netRate: "Download and upload speed right now.", rules: "Workspaces as tiny line banks, one line per window.",
    target: "Battery or volume inside a small target mark.", events: "The date and your next calendar event.",
    ticker: "A small running strip of recent messages.", spacer: "Empty room between widgets.",
    divider: "A thin line between widgets.", strip: "A live map of niri's scrolling strip of windows.",
    readout: "Live readings in one slim line, for a thin bottom bar.", record: "Starts and stops screen recording.",
    nightLight: "Night light on, off or on a schedule.", brightness: "Screen brightness; scroll to change it.",
    weather: "The weather outside right now.", oni: "Opens ONI, the assistant console.", mixer: "Opens the audio mixer.",
    privacy: "Privacy mode: OPEN or SEALED; click for the whitelist, right click to arm or disarm.",
    read4u: "Read4U: click reads the highlighted text aloud (again: stop), right click the clipboard, scroll switches the voice.",
    heading: "Today as a compass tape: the hours slide past, your next event below.",
    runTimer: "A focus timer. Click starts or pauses, scroll sets the minutes, right click resets.",
    contract: "Your next to-do with a tick box; scroll through them.", wallet: "CPU, heat, network and disk as joined pills.",
    hints: "Your main shortcuts with their keys; click one to use it."
};
var KIT_WIDGETS = {
    spectrum: "The audio visualizer, big: bars, ring, horizon or the 3D ridge.", orbitClock: "A large clock with orbiting hands and the date.",
    telemetryFan: "Readings fanned out from one point, the busiest one lit.", telemetryArcs: "CPU, memory and GPU as arc meters.",
    harness: "Your network links as cables, lit while data flows.", sectorRules: "Each workspace as a bank of lines, one per window.",
    wordWall: "The song or workspace name repeated in tilted rows.", target: "A value inside closing target marks.",
    lattice: "The month as a grid of marks, event days ticked.", ticker: "A running headline band with recent messages under it.",
    media: "What is playing, big, with cover art.", notifications: "Your recent messages.", toggles: "Quick switches: Wi-Fi, Bluetooth, quiet, mute, mic.",
    weather: "The temperature big, with the next days as bars. Needs weather on.", agenda: "Your next events down a timeline. Needs the calendar on.",
    graph: "The last minute of CPU, RAM, GPU or download as a trace.",
    vitals: "Memory as a shield bar, processor and heat, tilted like a helmet display.", crew: "Your three heaviest windows as squad members; click one to go there.",
    ammo: "Volume as an ammo counter. Scroll changes it, click mutes.", tiles: "Quick switches as ability tiles with their state on a key.",
    contracts: "Your to-do list as contract plates; click one to tick it.", loot: "New messages as a pick-up feed that steps away and fades.",
    runClock: "The focus timer, big. Click starts it, scroll sets the minutes.", vault: "Every window as an item: more memory, more cells.",
    tracks: "The next three days as an upgrade tree. Needs the calendar on.", rank: "Your workspace as a solid card with its number in kanji; scroll to switch.",
    menu: "Messages, agenda, to-dos and music with their counts, and a launch button.", triple: "The time three times, thin sliding to black. Or your own word.",
    globe: "A dithered planet lit from where the sun is, with the weather.", inspect: "What is playing, laid out like an item you inspect.",
    banner: "A serif headline banner: your text, a new message or the next event.", slab: "The time stacked in black on a slab of color.",
    titleCard: "The focused app's name as a title card.", cradle: "How full the disk is, with what is left on a tag.",
    rail: "A thin rail of switches that slide their name out under the pointer.", shells: "Your workspaces as a pick-one row.",
    ping: "The next event as a marker with a line up to its name.",
    defrag: "Disk use as a ring of blocks.", mosaic: "Every processor core as a column of blocks.",
    trajectory: "Today as a flight path with your events on it.", frames: "Your workspaces as frames standing in a row; click one.",
    breaking: "Floods orange when something needs you, a quiet line otherwise.", outline: "The date with the weekday on its side in outline.",
    ghost: "The newest message typing itself out, big.", halftone: "Tonight's moon in halftone dots.",
    shutter: "Two doors closing in on your next event.", patchBay: "Which app plays into which output, as cables. Click to mute or switch.",
    sweep: "Bluetooth devices on a sweep, with their battery.", pass: "The next event as a ticket.",
    ruleClock: "One line per hour, the current one thick with the time on it.", odometer: "Network traffic since the machine started, on mechanical digits.",
    checker: "Volume filling a checkerboard. Scroll changes it, click mutes.", schematic: "Heat pinned to the parts on a drawing of the case.",
    barcode: "Memory in use as a barcode.", seismo: "Two minutes of download and upload, back to back.",
    year: "A mark for every day of the year.", slice: "The time cut into strips, one of them slipped.",
    twin: "The weather in two languages. Needs weather on.", wordFlood: "The song title as a wall of tilted type. Click plays or pauses.",
    holdRing: "Hold it until the ring closes to power off, or suspend, reboot, log out or lock.", fax: "Your last screenshot, dithered. Click opens it."
};
function widgetAbout(id, kit) { return (kit ? KIT_WIDGETS : BAR_WIDGETS)[id] || KIT_WIDGETS[id] || BAR_WIDGETS[id] || ""; }
