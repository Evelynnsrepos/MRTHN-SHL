.pragma library
// Calendar events from scripts/mrthn-calendar (evolution-data-server). The output is checked here:
// event text is someone else's data (anyone can invite you), so it is kept as short plain strings.

var MAX = 300;

function str(v, n) { return typeof v === "string" ? v.replace(/\s+/g, " ").trim().slice(0, n) : ""; }

// text -> { events: [{ calendar, color, summary, location, start, end, allDay }] (start/end in ms), error }
function parse(text) {
    var d;
    try { d = JSON.parse(text); } catch (e) { return { events: [], error: "calendar reader gave no answer" }; }
    if (!d || typeof d !== "object") return { events: [], error: "calendar reader gave no answer" };
    if (d.ok !== true) return { events: [], error: str(d.error, 120) || "calendar unavailable" };
    var out = [];
    (Array.isArray(d.events) ? d.events : []).slice(0, MAX).forEach(function (e) {
        if (!e || typeof e.start !== "number" || typeof e.end !== "number" || !isFinite(e.start) || !isFinite(e.end)) return;
        out.push({
            calendar: str(e.calendar, 60), color: /^#[0-9A-Fa-f]{6}$/.test(e.color) ? e.color : "",
            summary: str(e.summary, 120) || "(no title)", location: str(e.location, 80),
            start: e.start * 1000, end: Math.max(e.end, e.start) * 1000, allDay: e.allDay === true
        });
    });
    out.sort(function (a, b) { return a.start - b.start; });
    return { events: out, error: "" };
}

// events still running or starting from now on
function upcoming(events, now, n) {
    return events.filter(function (e) { return e.end > now; }).slice(0, n);
}

// day numbers (1..31) of the given month that have an event, as { day: true }
function busyDays(events, year, month) {
    var first = new Date(year, month, 1).getTime(), next = new Date(year, month + 1, 1).getTime(), out = {};
    events.forEach(function (e) {
        if (e.end <= first || e.start >= next) return;
        // an all-day event ends at midnight of the next day; a timed event that ends exactly at midnight too
        var d = new Date(Math.max(e.start, first)), last = Math.min(e.end - 1, next - 1);
        while (d.getTime() <= last) { out[d.getDate()] = true; d = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1); }
    });
    return out;
}

// "TODAY 17:00", "TUE 09:00", "TUE ALL DAY", "12.24 ALL DAY" (later than a week)
function when(e, now) {
    var s = new Date(e.start), n = new Date(now);
    var today = new Date(n.getFullYear(), n.getMonth(), n.getDate()).getTime();
    var day = new Date(s.getFullYear(), s.getMonth(), s.getDate()).getTime();
    var diff = Math.round((day - today) / 86400000);
    var names = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
    var pad = function (x) { return (x < 10 ? "0" : "") + x; };
    var label = diff <= 0 ? (e.start <= now ? "NOW" : "TODAY") : diff === 1 ? "TMRW" : diff < 7 ? names[s.getDay()] : pad(s.getMonth() + 1) + "." + pad(s.getDate());
    if (label === "NOW") return e.allDay ? "TODAY ALL DAY" : "NOW";
    return label + " " + (e.allDay ? "ALL DAY" : pad(s.getHours()) + ":" + pad(s.getMinutes()));
}
