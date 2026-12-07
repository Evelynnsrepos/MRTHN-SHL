import QtQuick
import qs.Widgets

// Empty space. Option: size (px, default 16).
WidgetBase { implicitWidth: vertical ? 1 : opt("size", 16); implicitHeight: vertical ? opt("size", 16) : 1 }
