import QtQuick
import qs.Theme
import qs.Services
import "../Services/features.js" as FeaturesJs

// The wallpaper with the edits from Settings › Wallpaper on it (shaders/grade.frag).
ShaderEffect {
    property var source
    readonly property var edit: Config.fileConfig.wallpaper
    property string color: edit.color
    property real hue: edit.hue * Math.PI / 180
    property real saturation: edit.saturation / 100
    property real warmth: edit.warmth / 100
    property real contrast: edit.contrast / 100
    property real brightness: edit.brightness / 100
    readonly property real look: FeaturesJs.SCHEMA.wallpaper.color.choices.indexOf(color)
    property real strength: edit.strength / 100
    property color cBg: Theme.bg
    property color cMain: Theme.main
    property color cAccent: Theme.accent
    property color cInk: Theme.ink
    fragmentShader: Qt.resolvedUrl("../shaders/grade.frag.qsb")
}
