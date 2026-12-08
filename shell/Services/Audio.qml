pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Default PipeWire output/input. `changed` fires on volume/mute changes (for the OSD),
// but not during the first second, while PipeWire reports its initial state.
Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool ready: !!(sink && sink.audio)

    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property bool muted: ready ? sink.audio.muted : false
    readonly property bool micMuted: source && source.audio ? source.audio.muted : false
    readonly property string deviceName: sink ? (sink.nickname || sink.description || sink.name || "") : ""

    property bool settled: false
    signal changed(string what)

    // mixer: devices and app streams (playback streams only; recording apps show under inputs' users)
    readonly property real maxVolume: Config.fileConfig.audio.maxVolume / 100
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property var sources: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && !n.isStream)
    readonly property var streams: Pipewire.nodes.values.filter(n => n.audio && n.isStream && n.isSink)
    property bool mixerOpen: false          // track every stream only while someone looks at them
    PwObjectTracker { objects: [root.sink, root.source].filter(n => !!n).concat(root.mixerOpen ? root.sinks.concat(root.sources, root.streams) : []) }
    function nodeName(n) {
        if (!n) return "";
        const p = n.properties || {};
        return p["application.name"] || n.nickname || n.description || p["media.name"] || n.name || "";
    }
    function nodeDetail(n) { const p = (n && n.properties) || {}; return p["media.name"] || ""; }
    function setVolume(n, v) { if (n && n.audio) { n.audio.volume = Math.round(Math.max(0, Math.min(maxVolume, v)) * 100) / 100; if (v > 0 && n.audio.muted) n.audio.muted = false; } }
    function useSink(n) { Pipewire.preferredDefaultAudioSink = n; }
    function useSource(n) { Pipewire.preferredDefaultAudioSource = n; }

    Timer { running: root.ready; interval: 1000; onTriggered: root.settled = true }

    onVolumeChanged: if (settled) changed("volume")
    onMutedChanged: if (settled) changed("volume")
    onMicMutedChanged: if (settled) changed("mic")

    // Steps never push past 100 %; a volume already above that (set elsewhere) is kept.
    function step(delta) {
        if (!ready) return;
        const v = sink.audio.volume;
        const target = Math.max(0, Math.min(Math.max(root.maxVolume, v), v + delta));
        sink.audio.volume = Math.round(target * 100) / 100;
        if (delta > 0 && sink.audio.muted) sink.audio.muted = false;
    }
    function toggleMute() { if (ready) sink.audio.muted = !sink.audio.muted; }
    function toggleMic() { if (source && source.audio) source.audio.muted = !source.audio.muted; }
}
