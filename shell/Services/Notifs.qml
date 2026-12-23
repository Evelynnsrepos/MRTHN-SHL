pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import "notifs.js" as NotifsJs
import "text.js" as TextJs

// Notification daemon. Every notification lands in `history` (plain, cleaned copies);
// live ones that pass the rate limit / do-not-disturb also show as popups.
Singleton {
    id: root

    property bool dnd: false
    property var history: []        // newest first: { id, app, summary, body, urgency, time, image, icon }
    property var popups: []         // live Notification objects currently shown
    property int unread: 0
    property var burst: ({})

    readonly property int maxPopups: Config.screens.notifications.max
    // game mode: a fullscreen window (a game, a video) holds popups; they still land in history
    readonly property var gameCfg: Config.fileConfig.gameMode
    readonly property bool gameQuiet: gameCfg.quietFullscreen && !!ToplevelManager.activeToplevel && ToplevelManager.activeToplevel.fullscreen
    property int heldDuringGame: 0
    onGameQuietChanged: if (!gameQuiet) heldDuringGame = 0

    function entryFor(n) {
        return {
            id: n.id,
            app: TextJs.clean(n.appName, 64),
            summary: TextJs.clean(n.summary, 200),
            body: TextJs.clean(n.body, 1200),
            urgency: n.urgency,
            time: Date.now(),
            image: NotifsJs.safeImage(n.image),
            icon: n.appIcon ? Quickshell.iconPath(TextJs.clean(n.appIcon, 200), true) : ""
        };
    }

    signal breaking(var entry)      // a critical message got through: the breaking-news band shows it

    function receive(n) {
        n.tracked = true;
        history = NotifsJs.pushHistory(history, entryFor(n));
        unread++;
        const r = NotifsJs.allowPopup(burst, n.appName, Date.now(), dnd, n.urgency);
        burst = r.burst;
        const held = gameQuiet && !(gameCfg.allowCritical && n.urgency === NotificationUrgency.Critical);
        if (held && r.allow) heldDuringGame++;
        if (r.allow && !held) {
            const others = popups.filter(p => p !== n);
            // Oldest non-critical popup gives way when the stack is full.
            while (others.length >= maxPopups) {
                const victim = others.slice().reverse().find(p => p.urgency !== NotificationUrgency.Critical) || others[others.length - 1];
                others.splice(others.indexOf(victim), 1);
            }
            popups = [n].concat(others);
            if (n.urgency === NotificationUrgency.Critical) breaking(history[0]);
        }
        n.closed.connect(() => root.popups = root.popups.filter(p => p !== n));
    }

    // Popup timed out: hide it but keep it in history.
    function hidePopup(n) { popups = popups.filter(p => p !== n); }
    function dismiss(n) { hidePopup(n); n.dismiss(); }
    function remove(id) {
        history = NotifsJs.removeHistory(history, id);
        const live = server.trackedNotifications.values.find(n => n.id === id);
        if (live) live.dismiss();
    }
    function clearAll() {
        history = [];
        popups = [];
        unread = 0;
        server.trackedNotifications.values.slice().forEach(n => n.dismiss());
    }
    function markRead() { unread = 0; }

    NotificationServer {
        id: server
        keepOnReload: false
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: false        // apps then send plain text; we render plain text anyway
        bodyHyperlinksSupported: false
        bodyImagesSupported: false
        actionsSupported: true
        imageSupported: true
        onNotification: n => root.receive(n)
    }
}
