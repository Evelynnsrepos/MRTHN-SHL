import QtQuick
import qs.Widgets
import Quickshell.Services.UPower
import qs.Theme

// Battery percent, "+" while charging; alarm color under `alarm` percent (default 15). Hidden on desktops.
ChipW {
    readonly property var dev: UPower.displayDevice
    readonly property int pct: dev ? Math.round(dev.percentage * 100) : 0
    show: !!dev && dev.isLaptopBattery
    tone: UPower.onBattery && pct <= opt("alarm", 15) ? Theme.alarm : Theme.main
    label: "BAT " + String(pct).padStart(3, "0") + (UPower.onBattery ? "" : "+")
    brief: String(pct)
}
