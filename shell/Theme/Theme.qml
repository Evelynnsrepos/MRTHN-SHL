pragma Singleton
import QtQuick
import Quickshell
import qs.Services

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
        NEURO:  { bg: palette.void,   main: palette.violet, accent: palette.cyan,   ink: palette.paper }
    })

    readonly property var current: channels[Config.channel] || channels.LIME
    readonly property color bg: current.bg
    readonly property color main: current.main
    readonly property color accent: current.accent
    readonly property color ink: current.ink
    readonly property color alarm: palette.red   // urgent states ignore the channel

    // Fonts are bundled (nix/fonts.nix) and loaded here so system fontconfig doesn't matter.
    readonly property FontLoader archivo: FontLoader { source: Qt.resolvedUrl("../fonts/Archivo.ttf") }
    readonly property FontLoader spaceGrotesk: FontLoader { source: Qt.resolvedUrl("../fonts/SpaceGrotesk.ttf") }
    readonly property FontLoader bigShoulders: FontLoader { source: Qt.resolvedUrl("../fonts/BigShouldersDisplay.ttf") }
    readonly property FontLoader departure: FontLoader { source: Qt.resolvedUrl("../fonts/DepartureMono.otf") }
    readonly property FontLoader jetbrains: FontLoader { source: Qt.resolvedUrl("../fonts/JetBrainsMono.ttf") }

    // Headline candidates for the lab; the chosen one becomes `headline`.
    readonly property var headlineCandidates: [archivo.name, spaceGrotesk.name, bigShoulders.name]
    property string headline: archivo.name
    readonly property string mono: jetbrains.name
    readonly property string micro: departure.name
    readonly property string cjk: "Noto Sans CJK SC"

    // Motion. `full` is the default; `calm` shortens motion and drops glitch/flood; `off` = reduced motion.
    readonly property string intensity: Config.intensity
    readonly property bool glitchOn: intensity === "full"
    readonly property bool motionOn: intensity !== "off"
    // One timing grammar for every panel: fast = a cut or a squeeze, base = a block arriving,
    // slow = a panel arriving, stagger = the gap between blocks. Pass through dur().
    readonly property int tFast: 130
    readonly property int tBase: 240
    readonly property int tSlow: 380
    readonly property int stagger: 55
    function dur(ms) { return intensity === "off" ? 0 : intensity === "calm" ? Math.round(ms * 0.6) : ms; }
}
