import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services

// Weather: temperature and a short word. Click opens the dashboard (forecast). Hidden until weather is on.
ChipW {
    show: Weather.enabled
    label: Weather.now ? String(Weather.now.temp) + Weather.unit + " " + Weather.now.word : Weather.error ? "WX ERR" : "WX …"
    brief: Weather.now ? String(Weather.now.temp) + "°" : "WX"
    tone: Weather.error ? Theme.alarm : Theme.main
    onClicked: if (panels && panels.dashboard) panels.dashboard.toggle()
    onSecondary: Weather.refresh()
}
