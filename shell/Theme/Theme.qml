pragma Singleton
import QtQuick
import Quickshell
import qs.Services
import "../Services/palette.js" as PaletteJs

// Design tokens from docs/PLAN.md section 1. Hex values are first guesses sampled from the
// reference video; tune them in the style lab.
Singleton {
    id: root

    readonly property var palette: ({
        void: "#050507", red: "#FF2A1F", lime: "#7FD400", green: "#3CF05A", yellow: "#F2EA10",
        pink: "#FF2E9A", blue: "#1428FF", cyan: "#36E6D4", violet: "#7A2BFF", paper: "#F2F2EE"
    })

    // Each channel: background, dominant, accent, ink (text on background).
    readonly property var channels: ({
        RED:    { bg: palette.void,   main: palette.red,    accent: palette.yellow, ink: palette.paper },
        LIME:   { bg: palette.void,   main: palette.lime,   accent: palette.paper,  ink: palette.paper },
        UPLINK: { bg: "#06082A",      main: palette.blue,   accent: palette.green,  ink: palette.paper },
        SIGNAL: { bg: palette.yellow, main: palette.red,    accent: palette.void,   ink: palette.void },
        VOX:    { bg: palette.pink,   main: palette.yellow, accent: palette.void,   ink: palette.void },
        NEURO:  { bg: palette.void,   main: palette.violet, accent: palette.cyan,   ink: palette.paper },
        // faction schemes: original palettes inspired by the game's six factions
        CYBERACME: { bg: "#07090A", main: "#D7FF1F", accent: "#36E6D4", ink: palette.paper },
        NUCALORIC: { bg: "#0C0610", main: "#FF3D9A", accent: "#FFE9C7", ink: palette.paper },
        TRAXUS:    { bg: "#0B0A08", main: "#FF6B1A", accent: "#9FB3C8", ink: palette.paper },
        MIDA:      { bg: "#0A0505", main: "#F2213B", accent: palette.paper, ink: palette.paper },
        ARACHNE:   { bg: "#08050C", main: "#B04CFF", accent: "#FF2A1F", ink: palette.paper },
        SEKIGUCHI: { bg: "#F1F3EF", main: "#0FA89A", accent: "#E8476F", ink: "#0B1110" }
    })

    // Where colors come from, in order: a color pinned in config.json, then the wallpaper (when
    // colors.source is "wallpaper" and the image gave usable colors), then the channel.
    readonly property var channelColors: channels[Config.channel] || channels.LIME
    readonly property ColorQuantizer quantizer: ColorQuantizer {
        source: Config.colorSource === "wallpaper" && Config.wallpaper ? "file://" + Config.wallpaper.split("/").map(encodeURIComponent).join("/") : ""
        depth: 4            // 16 swatches
        rescaleSize: 128
    }
    readonly property var wallColors: Config.colorSource === "wallpaper" ? PaletteJs.fromSwatches(quantizer.colors) : null
    readonly property var current: {
        const pin = Config.colors, w = wallColors, c = channelColors;
        const pick = k => PaletteJs.isColor(pin[k]) ? pin[k] : (w ? w[k] : c[k]);
        return { bg: pick("bg"), main: pick("main"), accent: pick("accent"), ink: pick("ink") };
    }
    property color bg: current.bg            // not readonly, so the Behaviors below can fade a palette change
    property color main: current.main
    property color accent: current.accent
    property color ink: current.ink
    readonly property color alarm: PaletteJs.isColor(Config.colors.alarm) ? Config.colors.alarm : palette.red   // urgent states ignore the channel
    Behavior on bg { ColorAnimation { duration: root.dur(400) } }
    Behavior on main { ColorAnimation { duration: root.dur(400) } }
    Behavior on accent { ColorAnimation { duration: root.dur(400) } }
    Behavior on ink { ColorAnimation { duration: root.dur(400) } }

    // Fonts are bundled (nix/fonts.nix) and loaded here so system fontconfig doesn't matter.
    readonly property FontLoader archivo: FontLoader { source: Qt.resolvedUrl("../fonts/Archivo.ttf") }
    readonly property FontLoader spaceGrotesk: FontLoader { source: Qt.resolvedUrl("../fonts/SpaceGrotesk.ttf") }
    readonly property FontLoader bigShoulders: FontLoader { source: Qt.resolvedUrl("../fonts/BigShouldersDisplay.ttf") }
    readonly property FontLoader departure: FontLoader { source: Qt.resolvedUrl("../fonts/DepartureMono.otf") }
    readonly property FontLoader jetbrains: FontLoader { source: Qt.resolvedUrl("../fonts/JetBrainsMono.ttf") }
    readonly property FontLoader zenKaku: FontLoader { source: Qt.resolvedUrl("../fonts/ZenKakuGothicNew-Black.ttf") }
    readonly property FontLoader instrumentSerif: FontLoader { source: Qt.resolvedUrl("../fonts/InstrumentSerif.ttf") }

    // Headline candidates for the lab; the chosen one becomes `headline`.
    readonly property var headlineCandidates: [archivo.name, spaceGrotesk.name, bigShoulders.name]
    property string headline: archivo.name
    readonly property string mono: jetbrains.name
    readonly property string micro: departure.name
    readonly property string cjk: "Noto Sans CJK SC"
    readonly property string serif: instrumentSerif.name
    readonly property string kanji: zenKaku.name    // bundled; the workspace label styles use it

    // Motion. `full` is the default; `calm` runs motion at 0.6x and never flashes or glitches (Cut, Glitch);
    // `off` = reduced motion: everything snaps to its end state, nothing loops, the boot sequence is skipped.
    readonly property string intensity: Config.intensity
    readonly property bool glitchOn: intensity === "full" && Config.timings.glitch
    readonly property bool motionOn: intensity !== "off"
    // One timing grammar for every panel: fast = a cut or a squeeze, base = a block arriving,
    // slow = a panel arriving, stagger = the gap between blocks. Pass through dur().
    // The four values and a global speed come from config.json "timings" (settings: C-07).
    readonly property int tFast: Config.timings.fast
    readonly property int tBase: Config.timings.base
    readonly property int tSlow: Config.timings.slow
    readonly property int stagger: Config.timings.stagger
    readonly property real speed: Config.timings.speed
    function dur(ms) { return intensity === "off" ? 0 : Math.round(ms * (intensity === "calm" ? 0.6 : 1) / speed); }
}
