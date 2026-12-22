.pragma library
// Media sources (MPRIS players): what to call them, which ones to leave out, and the queue the
// Spotify extension reports. Pure, so tests/run.mjs covers it. Everything here is other programs' text.

// a browser is one MPRIS player for all its tabs, so the page's address says what is really playing
var SITES = [
    ["music.youtube.com", "YouTube Music"], ["youtube.com", "YouTube"], ["youtu.be", "YouTube"], ["netflix.com", "Netflix"],
    ["twitch.tv", "Twitch"], ["open.spotify.com", "Spotify"], ["soundcloud.com", "SoundCloud"], ["bandcamp.com", "Bandcamp"],
    ["disneyplus.com", "Disney+"], ["primevideo.com", "Prime Video"], ["crunchyroll.com", "Crunchyroll"], ["max.com", "Max"],
    ["tidal.com", "TIDAL"], ["deezer.com", "Deezer"], ["music.apple.com", "Apple Music"], ["vimeo.com", "Vimeo"]
];
function host(url) {
    var m = /^https?:\/\/(?:[^\/?#@]*@)?([^\/?#:]+)/i.exec(String(url || ""));
    return m ? m[1].toLowerCase().replace(/^www\./, "") : "";
}
// { name, via }: "Netflix" via "Zen"; via is empty when the app is the source itself
function source(identity, url) {
    var app = String(identity || "Player").replace(/^mozilla /i, ""), h = host(url), name = "";
    for (var i = 0; i < SITES.length && !name; i++) if (h === SITES[i][0] || h.slice(-SITES[i][0].length - 1) === "." + SITES[i][0]) name = SITES[i][1];
    name = name || h || app;
    return { name: name, via: name.toLowerCase() === app.toLowerCase() ? "" : app };
}
// playerctld mirrors another player: pausing "the others" would pause the one just started
function isMirror(dbusName) { return /(^|\.)playerctld$/.test(String(dbusName || "")); }

// Read4U is a player while it reads. A sentence read aloud must not stop the music for good.
function isReader(dbusName) { return /^org\.mpris\.MediaPlayer2\.read4u(\.|$)/.test(String(dbusName || "")); }

// One line from scripts/mrthn-queue: {"next": [{"title", "artist"}]}. null = not a queue.
function parseQueue(line, max) {
    var o;
    try { o = JSON.parse(line); } catch (e) { return null; }
    if (!o || !Array.isArray(o.next)) return null;
    return o.next.filter(function (t) { return t && typeof t.title === "string" && t.title; }).slice(0, max)
                 .map(function (t) { return { title: t.title.slice(0, 200), artist: typeof t.artist === "string" ? t.artist.slice(0, 200) : "" }; });
}
function time(s) {
    s = Math.max(0, Math.floor(s || 0));
    var h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60;
    return (h ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(s % 60).padStart(2, "0");
}
