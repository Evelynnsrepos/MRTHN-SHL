import QtQuick
import qs.Widgets
import qs.Services
import qs.Theme

// Privacy mode: OPEN, SEALED or NO VPN (armed, tunnel not up yet or dropped: everything held). Click opens the SIGNAL panel (whitelist, probe); right click arms or disarms (asks for your password).
ChipW {
    label: Privacy.busy ? "SIGNAL …" : "SIGNAL " + Privacy.word
    brief: Privacy.armed ? "SEAL" : "OPEN"
    selected: Privacy.armed
    tone: Privacy.armed ? Theme.alarm : Theme.main
    onClicked: if (panels && panels.signal) panels.signal.toggle(); else Privacy.toggle()
    onSecondary: Privacy.toggle()
}
