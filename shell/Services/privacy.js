.pragma library
// Privacy mode helpers: the whitelist name for a desktop entry, and the helper's list/accounts output.

// Same pattern the root helper accepts (scripts/mrthn-privacy valid_name).
var NAME = /^[A-Za-z0-9][A-Za-z0-9._+-]{0,63}$/;

// The name to whitelist for an app launched with `command` (a desktop entry's argv): the program's
// file name, or the Flatpak app id (the helper then allows everything under that app's folder).
function appName(command) {
    var c = (command || []).map(String).filter(function (a) { return a.length; });
    while (c.length && (c[0] === "env" || /^[A-Za-z_][A-Za-z0-9_]*=/.test(c[0]) || /^-/.test(c[0]) && c[0] !== "-")) c.shift();
    if (!c.length) return "";
    var bin = c[0].split("/").pop().replace(/^\./, "").replace(/-wrapped$/, "");
    if (bin === "flatpak") {
        var id = c.slice(1).filter(function (a) { return /^[A-Za-z0-9_-]+(\.[A-Za-z0-9_-]+){2,}$/.test(a); })[0];
        return id && NAME.test(id) ? id : "";
    }
    return NAME.test(bin) ? bin : "";
}

// `mrthn-privacy list` -> [{ name, account }]
function parseList(text) {
    return String(text || "").split("\n").map(function (l) { return l.trim().split(/\s+/); })
        .filter(function (p) { return p[0] && NAME.test(p[0]); })
        .map(function (p) { return { name: p[0], account: p[1] === "ACCOUNT" }; });
}

// `mrthn-privacy accounts` (the account list file) -> { lowercased name: what the account learns }
function parseAccounts(text) {
    var out = {};
    String(text || "").split("\n").forEach(function (l) {
        if (/^\s*(#|$)/.test(l)) return;
        var m = l.match(/^\s*(\S+)\s+(.*)$/);
        if (m && NAME.test(m[1])) out[m[1].toLowerCase()] = m[2].trim();
    });
    return out;
}

// What an account-tied app's account learns, or "" when it is not on the list. A Flatpak id counts as
// its parts too: com.spotify.Client is spotify.
function accountNote(name, accounts) {
    var parts = [String(name || "")].concat(String(name || "").split("."));
    for (var i = 0; i < parts.length; i++) { var k = parts[i].toLowerCase(); if (k && accounts[k]) return accounts[k]; }
    return "";
}
