.pragma library
// cava's raw ascii output: one frame per line, "12;40;7;...;" with values 0..max. Pure, so it is unit-tested.
function parseFrame(line, max) {
    var out = [];
    var parts = (line || "").split(";");
    for (var i = 0; i < parts.length && out.length < 256; i++) {
        if (parts[i] === "") continue;
        var v = Number(parts[i]);
        out.push(isFinite(v) ? Math.max(0, Math.min(1, v / max)) : 0);
    }
    return out;
}
// Fixed config text; only the bar count (a clamped integer) is filled in.
function config(bars, fps) {
    bars = Math.max(4, Math.min(128, Math.round(bars) || 32));
    fps = Math.max(10, Math.min(144, Math.round(fps) || 60));
    return "[general]\nbars = " + bars + "\nframerate = " + fps + "\n\n[input]\nmethod = pipewire\nsource = auto\n\n" +
           "[output]\nmethod = raw\nraw_target = /dev/stdout\ndata_format = ascii\nascii_max_range = 1000\n" +
           "bar_delimiter = 59\nframe_delimiter = 10\nchannels = mono\n\n[smoothing]\nnoise_reduction = 66\n";
}
