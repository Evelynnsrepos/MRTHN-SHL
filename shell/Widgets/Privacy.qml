import QtQuick
import qs.Widgets
import qs.Services
import qs.Theme

// Privacy mode: OPEN, SEALED or NO VPN (armed, tunnel not up yet or dropped: everything held). Click to arm or disarm (asks for your password).
ChipW {
    label: Privacy.busy ? "SIGNAL …" : "SIGNAL " + Privacy.word
    brief: Privacy.armed ? "SEAL" : "OPEN"
    selected: Privacy.armed
    tone: Privacy.armed ? Theme.alarm : Theme.main
    onClicked: Privacy.toggle()
}
