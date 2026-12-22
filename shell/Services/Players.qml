pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "media.js" as MediaJs

// The media sources (one MPRIS player per app), which one the cards show, and "one at a time":
// starting one pauses the rest (config media.oneAtATime).
Singleton {
    id: root
    readonly property var all: Mpris.players.values.filter(p => !MediaJs.isMirror(p.dbusName))
    property var picked: null            // chosen in the card, until something else starts
    property var last: null              // started most recently
    readonly property var current: [picked, last].find(p => p && all.indexOf(p) >= 0 && (p === picked || p.isPlaying))
                                   || all.find(p => p.isPlaying) || (all.indexOf(last) >= 0 ? last : all[0]) || null
    readonly property bool oneAtATime: Config.fileConfig.media.oneAtATime

    function source(p) { return MediaJs.source(p.identity, p.metadata["xesam:url"]); }
    function isSpotify(p) { return !!p && /\.spotify(\.|$)/.test(p.dbusName); }

    // players that were already running when the shell started are left alone
    property bool settled: false
    Timer { running: true; interval: 1500; onTriggered: root.settled = true }
    function started(p) {
        if (!settled || MediaJs.isReader(p.dbusName)) return;
        last = p;
        picked = null;
        if (oneAtATime) all.forEach(o => { if (o !== p && o.isPlaying && o.canPause) o.pause(); });
    }
    Instantiator {
        model: Mpris.players
        Connections {
            id: watch
            required property var modelData
            target: modelData
            function onIsPlayingChanged() { if (watch.modelData.isPlaying && !MediaJs.isMirror(watch.modelData.dbusName)) root.started(watch.modelData); }
            Component.onCompleted: onIsPlayingChanged()
        }
    }

    // Up next. MPRIS has no queue that Spotify or a browser fills in, so Spotify's comes from a small
    // Spicetify extension (spotify/mrthn-queue.js) through scripts/mrthn-queue, on 127.0.0.1 only.
    property var queue: []
    property bool linked: false          // the extension has reported at least once
    readonly property bool queueOn: Config.fileConfig.media.spotifyQueue && all.some(p => isSpotify(p))
    onQueueOnChanged: if (!queueOn) { queue = []; linked = false; }
    Process {
        running: root.queueOn && !retry.running
        command: [Quickshell.env("MRTHN_QUEUE") || "mrthn-queue"]
        stdout: SplitParser { onRead: line => { const q = MediaJs.parseQueue(line, 5); if (q) { root.queue = q; root.linked = true; } } }
        onExited: if (root.queueOn) { root.queue = []; root.linked = false; retry.start(); }
    }
    Timer { id: retry; interval: 10000 }
}
