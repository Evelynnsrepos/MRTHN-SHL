pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "config.js" as ConfigJs

// ~/.config/mrthn-shl/config.json, validated by config.js. A missing or broken file means defaults.
// IPC overrides (channel/intensity) last until the file changes or the shell restarts.
Singleton {
    id: root

    readonly property string path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/mrthn-shl/config.json"
    property var fileConfig: ConfigJs.defaults()
    property var warnings: []
    property string channelOverride: ""
    property string intensityOverride: ""

    readonly property var channels: ConfigJs.CHANNELS
    readonly property var intensities: ConfigJs.INTENSITIES
    readonly property string channel: channelOverride || fileConfig.channel
    readonly property string intensity: intensityOverride || fileConfig.intensity
    readonly property bool clipboard: fileConfig.clipboard === true
    readonly property string terminal: typeof fileConfig.terminal === "string" ? fileConfig.terminal : ""

    function apply(text) {
        const r = ConfigJs.parse(text);
        fileConfig = r.config;
        warnings = r.warnings;
        channelOverride = "";
        intensityOverride = "";
        r.warnings.forEach(w => console.warn("[config]", w));
    }

    // Returns false for unknown values so IPC callers get a clear answer.
    function setChannel(name) {
        if (channels.indexOf(name) < 0) return false;
        channelOverride = name;
        return true;
    }
    function setIntensity(level) {
        if (intensities.indexOf(level) < 0) return false;
        intensityOverride = level;
        return true;
    }

    FileView {
        path: root.path
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.apply(text())
        onLoadFailed: root.apply("")
    }
}
