.pragma library
// Text from other programs (titles, notifications, metadata) is untrusted.
// Rendering goes through MText (PlainText); this trims it to a sane, single-purpose string.

function clean(value, maxLen) {
    var s = value === null || value === undefined ? "" : String(value);
    // Drop control chars (keep \n and \t), including bidi overrides that can disguise text.
    s = s.replace(/[\u0000-\u0008\u000B-\u001F\u007F‪-‮⁦-⁩]/g, "");
    var limit = maxLen || 512;
    if (s.length > limit) s = s.slice(0, limit - 1) + "…";
    return s;
}
