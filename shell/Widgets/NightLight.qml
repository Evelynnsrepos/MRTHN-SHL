import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services

// Night light: click cycles off / on / schedule, wheel changes the warmth, right click opens OPTICS.
ChipW {
    readonly property var n: Config.fileConfig.nightLight
    label: n.mode === "off" ? "NIGHT OFF" : n.mode === "on" ? "NIGHT " + n.temperature + "K" : "NIGHT AUTO"
    brief: "NL"
    selected: Display.nightOn && n.mode === "on"
    tone: n.mode === "off" ? Qt.alpha(light, 0.6) : opts.tone ? main : Theme.accent
    onClicked: Display.cycleNight()
    onWheel: dir => Config.save({ nightLight: { temperature: Math.max(1500, Math.min(6000, n.temperature - dir * 100)) } })
    onSecondary: if (panels && panels.optics) panels.optics.toggle()
}
