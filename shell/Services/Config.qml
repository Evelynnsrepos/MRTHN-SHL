pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "config.js" as ConfigJs
import "layout.js" as LayoutJs
import "features.js" as FeaturesJs

// ~/.config/mrthn-shl/config.json, validated by config.js. A missing or broken file means defaults.
// IPC overrides (channel/intensity/colors/wallpaper) last until the file changes or the shell restarts.
Singleton {
    id: root

    // MRTHN_CONFIG_DIR: the preview points this at its own folder, so the settings screen there never edits your real file
    readonly property string dir: Quickshell.env("MRTHN_CONFIG_DIR") || ((Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/mrthn-shl")
    readonly property string path: dir + "/config.json"
    property var fileConfig: ConfigJs.defaults()
    property var warnings: []
    property string channelOverride: ""
    property string intensityOverride: ""
    property string sourceOverride: ""
    property string wallpaperOverride: ""

    readonly property var channels: ConfigJs.CHANNELS
    readonly property var intensities: ConfigJs.INTENSITIES
    readonly property string channel: channelOverride || fileConfig.channel
    readonly property string intensity: intensityOverride || fileConfig.intensity
    readonly property bool clipboard: fileConfig.clipboard === true
    readonly property string terminal: typeof fileConfig.terminal === "string" ? fileConfig.terminal : ""
    readonly property bool background: fileConfig.background === true
    readonly property bool wallpaperEdited: FeaturesJs.wallpaperEdited(fileConfig.wallpaper)
    readonly property bool appTheme: fileConfig.appTheme === true
    readonly property bool calendar: fileConfig.calendar === true
    readonly property string wallpaperDir: {
        const p = fileConfig.wallpaperDir || "~/Pictures/Wallpapers";
        return p.startsWith("~/") ? Quickshell.env("HOME") + p.slice(1) : p;
    }
    readonly property var layout: fileConfig.layout || LayoutJs.layoutDefaults()
    readonly property var timings: fileConfig.timings || LayoutJs.timingDefaults()
    readonly property var screens: fileConfig.screens || LayoutJs.screenDefaults()
    readonly property var presets: LayoutJs.PRESET_NAMES
    readonly property var screenChoices: LayoutJs.SCREEN_CHOICES
    // the full profile (edges, sidebar, dock) one monitor uses
    function profileFor(output) { return LayoutJs.profileFor(layout, output); }
    function wsLabel(name, idx) { return LayoutJs.wsLabel(screens.wsLabels, name, idx); }
    // one glyph for a workspace square: "" (plain square), "3" or "三"
    function wsShort(idx) { return screens.wsLabels === "name" ? "" : screens.wsLabels === "number" ? String(idx) : LayoutJs.cjkNumber(idx); }
    readonly property bool wsKanji: ["chinese", "japanese", "marathon"].indexOf(screens.wsLabels) >= 0
    readonly property var colors: fileConfig.colors || ConfigJs.defaults().colors
    readonly property string colorSource: sourceOverride || colors.source
    // ~ means the home folder; the path only ever becomes an image source, never a command
    readonly property string wallpaper: {
        const p = wallpaperOverride || colors.wallpaper || "";
        return p.startsWith("~/") ? Quickshell.env("HOME") + p.slice(1) : p;
    }

    function apply(text) {
        const r = ConfigJs.parse(text);
        fileConfig = r.config;
        warnings = r.warnings;
        channelOverride = "";
        intensityOverride = "";
        sourceOverride = "";
        wallpaperOverride = "";
        r.warnings.forEach(w => console.warn("[config]", w));
    }

    // Returns false for unknown values so IPC callers get a clear answer.
    function setChannel(name) {
        if (channels.indexOf(name) < 0) return false;
        channelOverride = name;
        sourceOverride = "channel";
        return true;
    }
    // `wallpaper <path>` for wallpaper tools: use this image's colors from now on (until the file changes)
    function setWallpaper(p) {
        if (!ConfigJs.validPath(p) || !(p.startsWith("/") || p.startsWith("~/"))) return false;
        wallpaperOverride = p;
        sourceOverride = "wallpaper";
        return true;
    }
    // Settings screen: write the file with these changes. The file watcher then applies it (and drops
    // IPC overrides), so what you see is always what is saved. Returns the warnings for refused values.
    function save(changes) {
        const r = ConfigJs.withChanges(fileConfig, changes);
        const text = ConfigJs.serialize(r.config);
        if (!dirMade) { pendingSave = text; mkdir.running = true; }
        else file.setText(text);
        apply(text);            // don't wait for the watcher (it may not see a file that didn't exist yet)
        return r.warnings;
    }
    property bool dirMade: false
    property string pendingSave: ""
    Process {
        id: mkdir
        command: ["mkdir", "-p", "--", root.dir]
        onExited: { root.dirMade = true; if (root.pendingSave) { file.setText(root.pendingSave); root.pendingSave = ""; } }
    }

    function setColorSource(src) {
        if (ConfigJs.SOURCES.indexOf(src) < 0) return false;
        sourceOverride = src;
        return true;
    }
    function setIntensity(level) {
        if (intensities.indexOf(level) < 0) return false;
        intensityOverride = level;
        return true;
    }

    FileView {
        id: file
        path: root.path
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.apply(text())
        onLoadFailed: root.apply("")
    }
}
