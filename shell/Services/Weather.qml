pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "features.js" as FeaturesJs

// Weather from open-meteo.com (no account, no key). Opt-in, because it is a network request that
// tells the service your rough location. The place name is looked up once per change.
Singleton {
    id: root
    readonly property var cfg: Config.fileConfig.weather
    readonly property bool enabled: cfg.enabled && cfg.place !== "" && !Privacy.armed   // privacy mode: no network call
    readonly property string unit: cfg.units === "imperial" ? "°F" : "°C"
    property var now: null           // { temp, feels, word, wind, humidity, days: [{ date, max, min, word }] }
    property string placeName: ""
    property string error: ""
    property var coords: null
    property string coordsFor: ""

    function refresh() {
        if (!enabled) return;
        if (coordsFor !== cfg.place) {
            coords = null; geo.command = ["curl", "-fsS", "--max-time", "15", FeaturesJs.geocodeUrl(cfg.place)]; geo.running = true;
            return;
        }
        if (coords) { fetch.command = ["curl", "-fsS", "--max-time", "15", FeaturesJs.weatherUrl(coords.lat, coords.lon, cfg.units)]; fetch.running = true; }
    }
    onEnabledChanged: { now = null; error = ""; refresh(); }
    readonly property string key: cfg.place + "|" + cfg.units
    onKeyChanged: refresh()

    Timer { running: root.enabled; repeat: true; interval: root.cfg.refreshMin * 60000; triggeredOnStart: true; onTriggered: root.refresh() }
    Process {
        id: geo
        stdout: StdioCollector {
            onStreamFinished: {
                const g = FeaturesJs.parseGeocode(text);
                if (!g) { root.error = "PLACE NOT FOUND"; return; }
                root.coords = g; root.coordsFor = root.cfg.place; root.placeName = g.name; root.refresh();
            }
        }
        onExited: code => { if (code !== 0) root.error = "NO LINK // GEOCODER"; }
    }
    Process {
        id: fetch
        stdout: StdioCollector {
            onStreamFinished: {
                const w = FeaturesJs.parseWeather(text);
                if (w) { root.now = w; root.error = ""; } else root.error = "BAD REPLY";
            }
        }
        onExited: code => { if (code !== 0) root.error = "NO LINK // FORECAST"; }
    }
}
