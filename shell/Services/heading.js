.pragma library
// The compass tape: hour marks around now. now in ms, w px wide, `span` hours visible.
// Returns [{ x, text }] with "" for the half-hour dots; nothing inside `gap` px of the middle.
function marks(now, w, span, gap) {
    var d = new Date(now), per = w / span, out = [];
    var h0 = d.getHours() + d.getMinutes() / 60;
    for (var k = Math.ceil((h0 - span / 2) * 2); k <= (h0 + span / 2) * 2; k++) {
        var x = w / 2 + (k / 2 - h0) * per;
        if (Math.abs(x - w / 2) < gap) continue;
        out.push({ x: x, text: k % 2 ? "" : String(((k / 2) % 24 + 24) % 24).padStart(2, "0") });
    }
    return out;
}
// where a time sits on the tape, or -1 when it is off it
function at(ms, now, w, span) { var x = w / 2 + (ms - now) / 3600000 * w / span; return x < 0 || x > w ? -1 : x; }
