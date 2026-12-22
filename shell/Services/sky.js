.pragma library
// Moon phase and sun times from the clock and a place, no network. Good to a few minutes.
var DAY = 86400000, RAD = Math.PI / 180;

// { age: 0-1 through the cycle, lit: 0-1, waxing, name }
function moon(ms) {
    var d = ms / DAY - 10957.5;                                       // days since J2000
    var ms0 = (357.529 + 0.98560028 * d) * RAD, mm = (134.963 + 13.064993 * d) * RAD, el = (297.850 + 12.190749 * d) * RAD;
    // elongation with its largest corrections
    var e = el / RAD + 6.289 * Math.sin(mm) - 2.1 * Math.sin(ms0) + 1.274 * Math.sin(2 * el - mm) + 0.658 * Math.sin(2 * el);
    var age = ((e / 360) % 1 + 1) % 1, lit = (1 - Math.cos(age * 2 * Math.PI)) / 2;
    var name = lit < 0.03 ? "NEW" : lit > 0.97 ? "FULL" : Math.abs(lit - 0.5) < 0.05 ? (age < 0.5 ? "FIRST QUARTER" : "LAST QUARTER") : age < 0.5 ? "WAXING" : "WANING";
    return { age: age, lit: lit, waxing: age < 0.5, name: name };
}
// today's { rise, set } in ms, or null when the sun stays up or down all day
function sun(ms, lat, lon) {
    var n = Math.round(ms / DAY - 10957.5 + lon / 360), j = n - lon / 360;
    var m = (357.5291 + 0.98560028 * j) % 360, c = 1.9148 * Math.sin(m * RAD) + 0.02 * Math.sin(2 * m * RAD);
    var l = (m + c + 282.9372) % 360, noon = j + 0.0053 * Math.sin(m * RAD) - 0.0069 * Math.sin(2 * l * RAD);
    var dec = Math.asin(Math.sin(l * RAD) * Math.sin(23.4397 * RAD));
    var h = (Math.sin(-0.833 * RAD) - Math.sin(lat * RAD) * Math.sin(dec)) / (Math.cos(lat * RAD) * Math.cos(dec));
    if (h < -1 || h > 1) return null;
    var w = Math.acos(h) / RAD / 360, at = function (x) { return (x + 10957.5) * DAY; };
    return { rise: at(noon - w), set: at(noon + w) };
}
