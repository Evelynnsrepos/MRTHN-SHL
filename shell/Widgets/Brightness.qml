import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services

// Brightness of this edge's monitor over DDC: wheel steps it, click opens OPTICS. Hidden until DDC is on.
ChipW {
    readonly property int lvl: Display.level(output)
    show: Config.fileConfig.brightness.ddc
    label: lvl < 0 ? "LUM --" : "LUM " + String(lvl).padStart(3, "0")
    brief: lvl < 0 ? "--" : String(lvl).padStart(3, "0")
    tone: opts.tone ? main : Theme.accent
    onWheel: dir => Display.step(output, dir)
    onClicked: if (panels && panels.optics) panels.optics.toggle()
    onSecondary: if (panels && panels.optics) panels.optics.toggle()
}
