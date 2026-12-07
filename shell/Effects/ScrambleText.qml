import QtQuick
import qs.Theme
import qs.Components
import "../Services/text.js" as TextJs

// Types `target` in left to right; unrevealed characters cycle through noise glyphs.
// `target` may come from other programs (window titles), so it is cleaned like MText's `raw`.
MText {
    id: root
    property string target: ""
    property int step: 28           // ms per frame
    readonly property string goal: TextJs.clean(target, maxLength)
    property int revealed: goal.length
    readonly property string noise: "#%&@$/\\<>_=+0123456789ABCDEFX░▒▓"

    function play() {
        if (!Theme.motionOn) { revealed = goal.length; text = goal; return; }
        revealed = 0;
        ticker.restart();
    }

    text: goal
    elide: Text.ElideNone
    onGoalChanged: play()

    Timer {
        id: ticker
        interval: root.step; repeat: true
        onTriggered: {
            const g = root.goal;
            root.revealed = Math.min(g.length, root.revealed + Math.max(1, Math.ceil(g.length / 24)));
            let s = g.slice(0, root.revealed);
            for (let i = root.revealed; i < g.length; i++)
                s += g[i] === " " ? " " : root.noise[Math.floor(Math.random() * root.noise.length)];
            root.text = s;
            if (root.revealed >= g.length) stop();
        }
    }
}
