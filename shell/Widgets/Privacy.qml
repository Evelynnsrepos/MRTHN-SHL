import QtQuick
import qs.Widgets
import qs.Services
import qs.Theme

// Privacy mode: OPEN, SEALED or BREACH (armed but the VPN dropped). Click to arm or disarm (asks for your password).
ChipW {
    label: Privacy.busy ? "SIGNAL …" : "SIGNAL " + Privacy.word
    brief: Privacy.armed ? "SEAL" : "OPEN"
    selected: Privacy.armed
    tone: Privacy.armed ? Theme.alarm : Theme.main
    onClicked: Privacy.toggle()
}
