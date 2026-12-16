pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "calendar.js" as CalJs

// Upcoming events for the dashboard, from evolution-data-server: the calendars you added in GNOME
// Online Accounts (Google and others) or Evolution. Off unless config.json says "calendar": true.
// The shell only reads; signing in and tokens stay with GNOME.
Singleton {
    id: root

    readonly property bool enabled: Config.calendar && !Privacy.armed   // privacy mode: account calendars stay quiet
    property var events: []
    property string error: ""
    property real updated: 0          // ms; 0 = never

    // from the start of last month's last week to five weeks ahead: the month grid plus what is next
    function refresh() {
        if (!enabled || reader.running) return;
        const now = new Date();
        const from = new Date(now.getFullYear(), now.getMonth(), 1);
        from.setDate(from.getDate() - 7);
        const to = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 35);
        reader.command = [Quickshell.env("MRTHN_CALENDAR") || "mrthn-calendar",
                          String(Math.floor(from.getTime() / 1000)), String(Math.floor(to.getTime() / 1000))];
        reader.running = true;
    }
    // the dashboard asks on open; a minute-old list is fresh enough
    function refreshIfStale() { if (Date.now() - updated > 60000) refresh(); }

    onEnabledChanged: { if (enabled) refresh(); else { events = []; error = ""; updated = 0; } }
    Component.onCompleted: if (enabled) refresh()

    Timer { interval: 10 * 60 * 1000; repeat: true; running: root.enabled; onTriggered: root.refresh() }

    Process {
        id: reader
        // the preview runs in its own D-Bus session; MRTHN_CALENDAR_BUS points the reader back at yours
        environment: Quickshell.env("MRTHN_CALENDAR_BUS") ? { DBUS_SESSION_BUS_ADDRESS: Quickshell.env("MRTHN_CALENDAR_BUS") } : ({})
        // parse when the output is complete (onExited can fire before the last bytes arrive)
        stdout: StdioCollector {
            onStreamFinished: {
                const r = CalJs.parse(text);
                if (!r.error) root.events = r.events;
                root.error = r.error;
                root.updated = Date.now();
                if (r.error) console.warn("[calendar]", r.error);
            }
        }
    }
}
