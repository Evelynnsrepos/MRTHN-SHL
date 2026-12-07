import QtQuick
import qs.Widgets
import qs.Services

// Opens clipboard history (hidden while clipboard history is off in the config).
ChipW { show: Config.clipboard; label: "CLIP"; brief: "CLP"; onClicked: if (panels && panels.clipboard) panels.clipboard.toggle() }
