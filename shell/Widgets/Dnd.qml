import QtQuick
import qs.Widgets
import qs.Services

// Do not disturb on/off.
ChipW { label: "DND"; selected: Notifs.dnd; onClicked: Notifs.dnd = !Notifs.dnd }
