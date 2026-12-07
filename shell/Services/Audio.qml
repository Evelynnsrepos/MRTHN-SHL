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

    PwObjectTracker { objects: [root.sink, root.source].filter(n => !!n) }

    Timer { running: root.ready; interval: 1000; onTriggered: root.settled = true }

    onVolumeChanged: if (settled) changed("volume")
    onMutedChanged: if (settled) changed("volume")
    onMicMutedChanged: if (settled) changed("mic")

    // Steps never push past 100 %; a volume already above that (set elsewhere) is kept.
    function step(delta) {
        if (!ready) return;
        const v = sink.audio.volume;
        const target = Math.max(0, Math.min(Math.max(1, v), v + delta));
        sink.audio.volume = Math.round(target * 100) / 100;
        if (delta > 0 && sink.audio.muted) sink.audio.muted = false;
    }
    function toggleMute() { if (ready) sink.audio.muted = !sink.audio.muted; }
    function toggleMic() { if (source && source.audio) source.audio.muted = !source.audio.muted; }
}
