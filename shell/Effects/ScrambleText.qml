import QtQuick
import qs.Theme
import qs.Components

// Types `target` in left to right; unrevealed characters cycle through noise glyphs.
MText {
    id: root
    property string target: ""
    property int step: 28           // ms per frame
    property int revealed: target.length
    readonly property string noise: "#%&@$/\\<>_=+0123456789ABCDEFX░▒▓"

    function play() {
        if (!Theme.motionOn) { revealed = target.length; text = target; return; }
        revealed = 0;
        ticker.restart();
    }

    text: target
    elide: Text.ElideNone
    onTargetChanged: play()

    Timer {
        id: ticker
        interval: root.step; repeat: true
        onTriggered: {
            root.revealed = Math.min(root.target.length, root.revealed + Math.max(1, Math.ceil(root.target.length / 24)));
            let s = root.target.slice(0, root.revealed);
            for (let i = root.revealed; i < root.target.length; i++)
                s += root.target[i] === " " ? " " : root.noise[Math.floor(Math.random() * root.noise.length)];
            root.text = s;
            if (root.revealed >= root.target.length) stop();
        }
    }
}
