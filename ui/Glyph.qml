import QtQuick
import org.kde.kirigami.primitives as K
import qs.core

// A one-color icon from the icon theme
K.Icon {
    property real size: 18
    implicitWidth: size
    implicitHeight: size
    isMask: true
    color: Config.v.textColor
}
