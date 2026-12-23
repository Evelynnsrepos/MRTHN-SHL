import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services

// Opens ONI. Lit while ONI is answering.
ChipW {
    label: Oni.busy ? "ONI ▸▸" : "ONI"
    selected: (!!panels && !!panels.oni && panels.oni.open) || Oni.busy
    tone: opts.tone ? main : Theme.accent
    onClicked: if (panels && panels.oni) panels.oni.toggle()
}
