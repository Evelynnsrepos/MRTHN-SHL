pragma Singleton
import Quickshell

// The open bar pop-ups: one (overflow menu, tray menu, a widget opened full size), or one opened from
// inside another. Opening a new one or clicking the shell's own wallpaper closes them; the compositor
// itself only closes them for clicks on windows.
Singleton {
    property var chain: []
    function has(who) { return chain.indexOf(who) >= 0; }
    function show(who, inside) { chain = chain.slice(0, chain.indexOf(inside) + 1).concat([who]); }
    function drop(who) { const i = chain.indexOf(who); if (i >= 0) chain = chain.slice(0, i); }
    function toggle(who, inside) { if (has(who)) drop(who); else show(who, inside); }
}
