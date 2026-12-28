pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Services
import qs.Theme
import "../Services/apptheme.js" as AppJs

// Other apps follow the shell's colors when config.json says "appTheme": true.
// Each change writes the shell's own theme files into <config dir>/theme (plus MRTHN.colors, colors.kdl
// and Steam's matugen.css), then hooks the apps up with small edits to their config files: an @import, an
// include line, a few INI keys. Those edits only add or set what they need, are skipped for files that are
// symlinks, sit in a symlinked folder (home-manager, a dotfiles repo) or are read-only, and the first time
// a file is touched a copy is kept next to it as <file>.mrthn-bak.
// MRTHN_APPTHEME_HOME (the preview sets it) moves all of this into a scratch folder and sends no
// reload signals, so trying it never touches your real apps.
Singleton {
    id: root

    readonly property bool enabled: Config.appTheme
    readonly property bool sandboxed: !!Quickshell.env("MRTHN_APPTHEME_HOME")   // unset is null, not ""
    readonly property string home: Quickshell.env("MRTHN_APPTHEME_HOME") || Quickshell.env("HOME")
    readonly property string cfg: sandboxed ? home + "/.config" : (Quickshell.env("XDG_CONFIG_HOME") || home + "/.config")
    readonly property string data: sandboxed ? home + "/.local/share" : (Quickshell.env("XDG_DATA_HOME") || home + "/.local/share")
    readonly property string tplDir: Quickshell.shellDir + "/AppTheme/templates/"

    property string status: enabled ? "WAITING" : "OFF"     // which apps were themed (ipc status)
    property string summary: ""                              // short form for the settings screen
    property var manual: []                                  // lines you have to add yourself (symlinked or read-only files)
    property var hookQueue: []                               // post_hook lines still to run

    // Own files: always rewritten. `when`: the folder that must already exist (the app is installed), or "" for always.
    // Theme files live in the shell's own folder (theme/), so nothing lands in an app's config folder,
    // which may be a dotfiles repo; only the one-line hook-ups below go into your files.
    readonly property string themeDir: (sandboxed ? cfg + "/mrthn-shl" : Config.dir) + "/theme"
    readonly property var outputs: {
        const c = cfg, t = themeDir, steam = "/steamui/skins/Material-Theme/css/main/colors";
        return [
            { id: "gtk3",   path: t + "/gtk3.css",                      when: "",                 tpl: "gtk3.css" },
            { id: "gtk4",   path: t + "/gtk4.css",                      when: "",                 tpl: "gtk4.css" },
            { id: "kde",    path: data + "/color-schemes/MRTHN.colors", when: "",                 tpl: "kcolorscheme.colors" },
            { id: "qt5ct",  path: t + "/qt5ct.conf",                    when: c + "/qt5ct",       any: true, tpl: "qtct.conf" },
            { id: "qt6ct",  path: t + "/qt6ct.conf",                    when: c + "/qt6ct",       any: true, tpl: "qtct.conf" },
            { id: "niri",   path: Config.dir + "/colors.kdl",           when: "",                 tpl: "niri.kdl" },
            { id: "steam",  path: data + "/Steam" + steam + "/matugen.css", when: data + "/Steam" + steam, gen: "steamCss" },
            { id: "steam2", path: home + "/.steam/steam" + steam + "/matugen.css", when: home + "/.steam/steam" + steam, gen: "steamCss" },
            { id: "foot",   path: t + "/foot.ini",                      when: c + "/foot",        any: true, gen: "foot" },
            { id: "kitty",  path: t + "/kitty.conf",                    when: c + "/kitty",       any: true, gen: "kitty" },
            { id: "ghostty", path: t + "/ghostty",                      when: c + "/ghostty",     any: true, gen: "ghostty" },
            { id: "alacritty", path: t + "/alacritty.toml",             when: c + "/alacritty",   any: true, tpl: "alacritty.toml" },
            { id: "btop",   path: t + "/btop.theme",                    when: c + "/btop",        any: true, tpl: "btop.theme" },
            { id: "fuzzel", path: t + "/fuzzel.ini",                    when: c + "/fuzzel",      any: true, tpl: "fuzzel.conf" },
            // Discord mods only load themes from their own folder, so this one file goes there
            { id: "vencord", path: c + "/Vencord/themes/mrthn.css",     when: c + "/Vencord/themes", tpl: "discord-midnight.css" },
            { id: "vesktop", path: c + "/vesktop/themes/mrthn.css",     when: c + "/vesktop/themes", tpl: "discord-midnight.css" },
            // `any`: the app's folder only has to exist (it may be a dotfiles link); the file goes in our own
            // folder and appThemeByHand says how to link it in. Spotify needs a whole Spicetify theme folder.
            { id: "discord", path: t + "/discord.css",                  when: c + "/Vencord",     any: true, tpl: "discord-midnight.css" },
            { id: "spotify", path: t + "/spicetify/MRTHN/color.ini",    when: c + "/spicetify",   any: true, gen: "spicetifyIni" },
            { id: "spotify2", path: t + "/spicetify/MRTHN/user.css",    when: c + "/spicetify",   any: true, tpl: "spicetify.css" },
            { id: "vivaldi", path: t + "/vivaldi/mrthn.css",            when: c + "/vivaldi",     any: true, tpl: "vivaldi.css" },
            // Kate / KWrite editor colors (the window itself follows the KDE scheme)
            { id: "kate",   path: data + "/org.kde.syntax-highlighting/themes/MRTHN.theme", when: data + "/org.kde.syntax-highlighting/themes", tpl: "kate.theme" },
            // Tympanicz: "theme" in the file picks its Signal look, the rest is our colors (it watches the file).
            // Ours, not the Noctalia template for the same file: that one picks Noctalia's look.
            { id: "tympanicz", path: c + "/tympanicz/colors.json",      when: c + "/tympanicz",   tpl: "tympanicz.json" }
        ].concat(zenProfiles.reduce((a, z) => a.concat([
            { id: browser(z),       path: z + "/chrome/mrthn-userChrome.css",  when: "",       tpl: "zen-userChrome.css" },
            { id: browser(z) + "2", path: z + "/chrome/mrthn-userContent.css", when: "",       tpl: "zen-userContent.css" }
        ]), [])).concat(nocTemplates.map(n => (
            // `noc`: a file Noctalia generates from your own template, refilled with our colors while this shell runs.
            // It may sit in a dotfiles folder: that is where Noctalia writes it too.
            { id: "noctalia", path: n.output, noc: true, input: n.input, hook: n.hook }
        ))).concat([
            // Noctalia v5 no longer writes the yazi flavor, so this one is ours (backed up once)
            { id: "yazi",   path: c + "/yazi/flavors/noctalia.yazi/flavor.toml", when: c + "/yazi/flavors/noctalia.yazi", noc: true, bak: true, tpl: "yazi-flavor.toml" }
        ]);
    }
    // Edits to your config files. `create`: may create the file when it is missing.
    readonly property var hooks: {
        const c = cfg, t = themeDir;
        return [
            { id: "gtk3",    path: c + "/gtk-3.0/gtk.css",   create: true,  kind: "line", line: '@import url("file://' + t + '/gtk3.css");' },
            { id: "gtk4",    path: c + "/gtk-4.0/gtk.css",   create: true,  kind: "line", line: '@import url("file://' + t + '/gtk4.css");' },
            { id: "kde",     path: c + "/kdeglobals",        create: true,  kind: "kde" },
            { id: "qt5ct",   path: c + "/qt5ct/qt5ct.conf",  create: false, kind: "qt", scheme: t + "/qt5ct.conf" },
            { id: "qt6ct",   path: c + "/qt6ct/qt6ct.conf",  create: false, kind: "qt", scheme: t + "/qt6ct.conf" },
            { id: "foot",    path: c + "/foot/foot.ini",     create: false, kind: "foot", line: "include=" + t + "/foot.ini" },
            { id: "kitty",   path: c + "/kitty/kitty.conf",  create: false, kind: "line", line: "include " + t + "/kitty.conf" },
            { id: "ghostty", path: c + "/ghostty/config",    create: false, kind: "line", line: "config-file = ?" + t + "/ghostty" },
            { id: "ghostty2", path: c + "/ghostty/config.ghostty", create: false, kind: "line", line: "config-file = ?" + t + "/ghostty" },
            { id: "fuzzel",  path: c + "/fuzzel/fuzzel.ini", create: false, kind: "foot", line: "include=" + t + "/fuzzel.ini" },
            // hints: never edited (the app rewrites the file itself, or it is TOML/JSON); listed under
            // appThemeByHand until the file mentions our theme
            { id: "alacritty", path: c + "/alacritty/alacritty.toml", kind: "hint", needle: t + "/alacritty.toml",
              line: '[general] import = ["' + t + '/alacritty.toml"]' },
            { id: "btop",    path: c + "/btop/btop.conf",    kind: "hint", needle: t + "/btop.theme", line: 'color_theme = "' + t + '/btop.theme"' },
            { id: "vencord", path: c + "/Vencord/settings/settings.json", kind: "hint", needle: "mrthn.css",
              line: "ln -s " + t + "/discord.css " + c + "/Vencord/themes/mrthn.css (unless it is there), then turn on mrthn.css in Vencord settings > Themes" },
            { id: "vesktop", path: c + "/vesktop/settings/settings.json", kind: "hint", needle: "mrthn.css", line: "turn on the MRTHN theme in Vesktop settings > Themes" },
            { id: "spotify", path: c + "/spicetify/config-xpui.ini", kind: "hint", needle: "MRTHN",
              line: "ln -sfn " + t + "/spicetify/MRTHN " + c + "/spicetify/Themes/MRTHN && spicetify config current_theme MRTHN color_scheme mrthn && spicetify apply" },
            { id: "vivaldi", path: c + "/vivaldi/Default/Preferences", kind: "hint", needle: t + "/vivaldi",
              line: "vivaldi://experiments: allow CSS modifications, then Settings > Appearance > Custom UI Modifications: " + t + "/vivaldi (restart Vivaldi)" },
            { id: "kate",    path: c + "/katerc",            create: false, kind: "ini", line: "[KTextEditor Renderer] Color Theme=MRTHN", sets: { "KTextEditor Renderer": { "Auto Color Theme Selection": "false", "Color Theme": "MRTHN" } } }
        ].concat(zenProfiles.reduce((a, z) => a.concat([
            // Firefox reads userChrome/userContent only with this pref, and only at startup
            { id: browser(z),       path: z + "/user.js",                  create: true,  kind: "line", line: 'user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);' },
            { id: browser(z) + "2", path: z + "/chrome/userChrome.css",    create: true,  kind: "css",  line: '@import url("mrthn-userChrome.css");' },
            { id: browser(z) + "3", path: z + "/chrome/userContent.css",   create: true,  kind: "css",  line: '@import url("mrthn-userContent.css");' }
        ]), []));
    }

    readonly property string key: enabled ? JSON.stringify([Theme.current, String(Theme.alarm)]) : ""
    onKeyChanged: if (key) debounce.restart()
    onEnabledChanged: if (!enabled) status = "OFF"
    Timer { id: debounce; interval: 600; onTriggered: root.run() }

    // Zen and Firefox (native or Flatpak) profiles: every folder with a prefs.js. Both read the same
    // userChrome/userContent files; the Zen-only variables in them do nothing in Firefox.
    property var zenProfiles: []
    property var nocTemplates: []      // [theme.templates.user.*] of Noctalia v5's config.toml
    readonly property var zenRoots: [home + "/.zen", home + "/.var/app/app.zen_browser.zen/.zen",
        home + "/.mozilla/firefox", cfg + "/mozilla/firefox", home + "/.var/app/org.mozilla.firefox/.mozilla/firefox"]
    function browser(profile) { return profile.indexOf("/.zen/") >= 0 ? "zen" : "firefox"; }
    Process {
        id: zenScan
        command: ["sh", "-c", 'for r; do for f in "$r"/*/prefs.js; do [ -f "$f" ] && dirname -- "$f"; done; done; true', "zen"].concat(root.zenRoots)
        stdout: StdioCollector { onStreamFinished: { root.zenProfiles = text.split("\n").filter(l => l); root.probeNow(); } }
    }

    function run() {
        if (!enabled || probe.running || zenScan.running) { if (enabled) debounce.restart(); return; }
        status = "WORKING";
        const nc = hookFile.createObject(root, { path: cfg + "/noctalia/config.toml" });
        nocTemplates = AppJs.noctaliaTemplates(nc.text(), home)
            // these two have a Marathon theme of their own (outputs above); Noctalia's Spotify template would also restart Spotify
            .filter(n => n.output !== cfg + "/tympanicz/colors.json" && n.output.indexOf(cfg + "/spicetify/") !== 0);
        nc.destroy();
        zenScan.running = true;
    }
    function probeNow() {
        const args = ["sh", "-c", probeScript, "probe", home];
        const dirOf = p => p.replace(/\/[^/]*$/, "");
        outputs.forEach(o => {
            if (o.noc) args.push("x:" + (o.when || "/"), (o.bak ? "nb:" : "n:") + o.path);
            else if (o.any) args.push("x:" + o.when, "mx:" + dirOf(o.path));
            else args.push(o.when ? "d:" + o.when : "mk:" + dirOf(o.path));
        });
        hooks.forEach(h => args.push((h.kind === "hint" ? "r:" : "f:") + h.path));
        probe.command = args;
        probe.running = true;
    }

    // Reports which folders exist and what state each config file is in; backs a file up once before
    // its first edit. Paths arrive as arguments, never inside the script text.
    // A file counts as managed ("link") when it, or a folder on its way, is a symlink: home-manager or a
    // dotfiles repo owns it, so it is reported instead of edited.
    readonly property string probeScript: 'h="$1"; shift; hr="$(readlink -f -- "$h")"; ' +
        'own() { case "$1" in "$h"/*) [ "$(readlink -f -- "$1")" = "$hr${1#"$h"}" ];; *) [ "$(readlink -f -- "$1")" = "$1" ];; esac; }; ' +
        'for a; do p="${a#*:}"; case "$a" in ' +
        'mk:*) mkdir -p -- "$p" && own "$p" && echo "dir $p";; ' +
        'd:*) [ -d "$p" ] && own "$p" && echo "dir $p";; ' +
        'x:*) ok=; [ -e "$p" ] && ok=1 && echo "dir $p";; ' +
        'mx:*) [ -n "$ok" ] && mkdir -p -- "$p" && own "$p" && echo "dir $p";; ' +
        // a Noctalia-generated file: its folder may be a dotfiles link (Noctalia writes there too); nb: backs it up once
        'n:*|nb:*) d="$(dirname -- "$p")"; [ -n "$ok" ] && mkdir -p -- "$d" && { [ "${a%%:*}" = n ] || [ ! -f "$p" ] || [ -e "$p.mrthn-bak" ] || cp -p -- "$p" "$p.mrthn-bak"; } && echo "noc $p";; ' +
        'r:*) [ -f "$p" ] && echo "hint $p";; ' +
        'f:*) if [ -L "$p" ] || ! own "$p"; then [ -d "$(dirname -- "$p")" ] && echo "link $p"; elif [ -e "$p" ] && [ ! -w "$p" ]; then echo "ro $p"; ' +
        'elif [ -f "$p" ]; then [ -e "$p.mrthn-bak" ] || cp -p -- "$p" "$p.mrthn-bak"; echo "file:$(wc -c < "$p") $p"; ' +
        'elif [ -d "$(dirname -- "$p")" ]; then echo "none $p"; fi;; esac; done'

    Process {
        id: probe
        // the whole report, not onExited (which can fire before the last lines arrive)
        stdout: StdioCollector { onStreamFinished: root.apply(text) }
    }

    function apply(report) {
        const dirs = {}, files = {}, sizes = {};
        live.forEach(o => o.destroy());
        live = [];
        report.split("\n").forEach(l => {
            const i = l.indexOf(" ");
            if (i < 0) return;
            const kind = l.slice(0, i), p = l.slice(i + 1);
            if (kind === "dir") dirs[p] = true;
            else if (kind === "noc") files[p] = "noc";
            else if (kind.indexOf("file:") === 0) { files[p] = "file"; sizes[p] = parseInt(kind.slice(5)) || 0; }
            else files[p] = kind;
        });
        const cur = Theme.current;
        const r = AppJs.tokens({ bg: cur.bg, main: cur.main, accent: cur.accent, ink: cur.ink, alarm: String(Theme.alarm) });
        const t = r.tokens, done = [], miss = [], runHooks = [];
        let kdeText = "", kateName = "";
        outputs.forEach((o, i) => {
            if (o.noc) {
                if (files[o.path] !== "noc") return;
                try {
                    let tpl = o.tpl ? templates.objectAt(tplIndex(o.tpl)).text() : "";
                    if (o.input) { const iv = hookFile.createObject(root, { path: o.input }); tpl = iv.text(); iv.destroy(); }
                    if (!tpl) { console.warn("[apptheme] empty or unreadable template", o.input || o.tpl); return; }
                    const text = AppJs.render(tpl, t);
                    const ov = hookFile.createObject(root, { path: o.path });
                    live.push(ov);
                    const km = /\/org\.kde\.syntax-highlighting\/themes\/[^/]+$/.test(o.path) && /"name"\s*:\s*"([^"]+)"/.exec(text);
                    if (km) kateName = km[1];
                    done.push(o.id);
                    if (ov.text() === text) return;                          // unchanged: no write, no hook
                    ov.setText(text);
                    if (o.hook) runHooks.push(o.hook);
                } catch (e) { console.warn("[apptheme]", o.path, e); }
                return;
            }
            const dir = o.when || o.path.replace(/\/[^/]*$/, "");
            if (!dirs[dir] || (o.any && !dirs[o.path.replace(/\/[^/]*$/, "")])) return;
            let text;
            try { text = o.gen ? AppJs[o.gen](t) : AppJs.render(templates.objectAt(tplIndex(o.tpl)).text(), t); }
            catch (e) { console.warn("[apptheme]", o.id, e); return; }
            if (o.id === "kde") kdeText = text;
            outFiles.objectAt(i).setText(text);
            done.push(o.id);
        });
        hooks.forEach((h, i) => {
            const state = files[h.path];
            if (!state || (state === "none" && !h.create)) return;          // app not set up here: leave it alone
            if (h.kind === "hint") {
                if (state !== "hint") return;
                const hv = hookFile.createObject(root, { path: h.path });
                live.push(hv);
                if (hv.text().indexOf(h.needle) < 0) miss.push(h.path + ": " + h.line);
                return;
            }
            const want = h.kind === "kde" ? "MRTHN color scheme" : h.kind === "qt" ? "[Appearance] color_scheme_path=" + h.scheme + " custom_palette=true" : h.line;
            if (state === "link" || state === "ro") { miss.push(h.path + ": " + want); return; }
            if (h.kind === "kde" && !kdeText) return;
            const fv = hookFile.createObject(root, { path: h.path });
            live.push(fv);
            const old = state === "none" ? "" : fv.text();
            // never write over a file we could not read: that would wipe your settings
            if (state === "file" && sizes[h.path] > 0 && !old) { console.warn("[apptheme] could not read", h.path, "- leaving it alone"); return; }
            let next = null;
            if (h.kind === "line") next = AppJs.ensureLine(old, h.line);
            else if (h.kind === "foot") next = AppJs.ensureFootInclude(old, h.line);
            else if (h.kind === "css") next = AppJs.ensureFootInclude(old, h.line, /^\s*@import\b/);   // @import only works before other rules
            else if (h.kind === "ini") next = AppJs.iniMerge(old, h.id === "kate" && kateName ? { "KTextEditor Renderer": { "Auto Color Theme Selection": "false", "Color Theme": kateName } } : h.sets);
            else if (h.kind === "qt") next = AppJs.iniMerge(old, { Appearance: { color_scheme_path: h.scheme, custom_palette: "true" } });
            else if (h.kind === "kde") next = AppJs.iniMerge(old, AppJs.iniParse(kdeText));
            if (next !== null) fv.setText(next);
        });
        manual = miss;
        miss.forEach(m => console.warn("[apptheme] not touching a symlinked or read-only file, add this yourself:", m));
        const names = done.map(d => d.replace(/\d$/, "").toUpperCase()).filter((d, i, a) => a.indexOf(d) === i);
        status = names.join(" · ") + (miss.length ? " // " + miss.length + " BY HAND" : "");
        summary = names.length + " APPS" + (miss.length ? " · " + miss.length + " BY HAND" : "");
        if (!sandboxed) {
            notify.command = ["sh", "-c", notifyScript, "notify",
                done.indexOf("kde") >= 0 ? "1" : "0", done.indexOf("kitty") >= 0 ? "1" : "0", done.indexOf("ghostty") >= 0 ? "1" : "0",
                r.dark ? "prefer-dark" : "prefer-light",
                done.indexOf("spotify") >= 0 ? cfg + "/spicetify/config-xpui.ini" : ""];
            // the post_hook lines from your Noctalia config (e.g. rebuilding the KMaterial icons), as Noctalia runs them
            hookQueue = hookQueue.concat(runHooks.filter(h => hookQueue.indexOf(h) < 0));
            notifyDelay.restart();          // after the writes above have landed
        }
    }
    function tplIndex(name) { return tplNames.indexOf(name); }

    // Tell running apps: KDE apps re-read kdeglobals, kitty and ghostty reload their config,
    // GTK/libadwaita apps get the dark/light preference. Missing tools are fine.
    // NixOS runs them as .kitty-wrapped / .ghostty-wrapped (process names are cut at 15 characters).
    readonly property string notifyScript: '[ "$1" = 1 ] && dbus-send --session --type=signal /KGlobalSettings org.kde.KGlobalSettings.notifyChange int32:0 int32:0 2>/dev/null; ' +
        '[ "$2" = 1 ] && pkill -USR1 -x "[.]?kitty(-wrapped)?" 2>/dev/null; ' +
        '[ "$3" = 1 ] && pkill -USR2 -x "[.]?ghostty(-wrappe)?" 2>/dev/null; ' +
        '[ -n "$4" ] && gsettings set org.gnome.desktop.interface color-scheme "$4" 2>/dev/null; ' +
        // Spotify only picks up new colors through spicetify refresh (seen after a reload or restart), and only when our theme is the chosen one.
        // -n: never restart Spotify; spicetify closes the Flatpak and can't start it again
        '[ -n "$5" ] && grep -q "^current_theme *= *MRTHN *$" "$5" 2>/dev/null && command -v spicetify >/dev/null && spicetify -n refresh >/dev/null 2>&1; true'
    Timer { id: notifyDelay; interval: 300; onTriggered: { if (notify.running) restart(); else notify.running = true; root.runNextHooks(); } }
    // A hook can take a while (the icon build: ~20 s), so a color change meanwhile queues it again.
    // KDE apps keep icons in memory until told that they changed.
    function runNextHooks() {
        if (hookRun.running || !hookQueue.length) return;
        hookRun.command = ["sh", "-c", 'for h; do sh -c "$h" >/dev/null 2>&1; done; ' +
            'dbus-send --session --type=signal /KIconLoader org.kde.KIconLoader.iconChanged int32:0 2>/dev/null; true', "hooks"].concat(hookQueue);
        hookQueue = [];
        hookRun.running = true;
    }
    Process { id: hookRun; onRunningChanged: if (!running) root.runNextHooks() }
    Process { id: notify }

    readonly property var tplNames: ["gtk3.css", "gtk4.css", "kcolorscheme.colors", "qtct.conf", "niri.kdl", "alacritty.toml", "btop.theme", "fuzzel.conf", "discord-midnight.css",
                                      "spicetify.css", "vivaldi.css", "zen-userChrome.css", "zen-userContent.css", "kate.theme", "yazi-flavor.toml", "tympanicz.json"]
    Instantiator {
        id: templates
        model: root.tplNames
        delegate: FileView { required property string modelData; path: root.tplDir + modelData; blockLoading: true; printErrors: false }
    }
    Instantiator {
        id: outFiles
        model: root.outputs
        delegate: FileView { required property var modelData; path: modelData.path; preload: false; printErrors: false }
    }
    // A fresh reader per edit, so the text is what is on disk right now (a file created or edited
    // after the shell started included); kept until the next run so its write can finish.
    Component {
        id: hookFile
        FileView { blockLoading: true; printErrors: false }
    }
    property var live: []
}
