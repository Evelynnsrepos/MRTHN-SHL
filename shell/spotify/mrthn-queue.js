// Spicetify extension: tells the shell what Spotify plays next (scripts/mrthn-queue listens on this
// computer only). Copy into Spicetify's Extensions folder, then:
//   spicetify config extensions mrthn-queue.js && spicetify apply
(function mrthnQueue() {
    let ws = null, sent = "";
    function next() {
        const q = window.Spicetify && Spicetify.Queue;
        return ((q && q.nextTracks) || []).map(t => {
            const c = t.contextTrack || t, m = c.metadata || {};
            return { uri: c.uri || "", title: m.title || c.name || "", artist: m.artist_name || "" };
        }).filter(t => t.title && t.uri !== "spotify:delimiter").slice(0, 10).map(t => ({ title: t.title, artist: t.artist }));
    }
    // Spicetify has no event for a changed queue, so look every two seconds; only changes are sent
    setInterval(() => {
        if (!ws) {
            sent = "";
            ws = new WebSocket("ws://127.0.0.1:8975");
            ws.onclose = () => { ws = null; };
        }
        if (ws.readyState !== WebSocket.OPEN) return;
        const text = JSON.stringify({ next: next() });
        if (text !== sent) { ws.send(text); sent = text; }
    }, 2000);
})();
