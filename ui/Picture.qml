import QtQuick
import QtQuick.Effects
import org.kde.kirigami.primitives as K
import qs.core

// A full-color icon that follows the black and white setting
Item {
    id: root
    property var source
    property real size: 24
    property bool round: false
    property bool plain: false      // Ignores the icon opacity
    implicitWidth: size
    implicitHeight: size
    readonly property bool gray: Config.v.grayscale && Config.v.iconSaturation < 1
    K.Icon {
        id: icon
        anchors.fill: parent
        source: root.source
        opacity: root.plain ? 1 : Config.v.iconOpacity
        visible: !fx.active
    }
    Rectangle {
        id: circle
        anchors.fill: parent
        radius: width / 2
        visible: false
        layer.enabled: root.round
    }
    Loader {
        id: fx
        anchors.fill: parent
        active: root.gray || root.round
        sourceComponent: MultiEffect {
            source: icon
            opacity: root.plain ? 1 : Config.v.iconOpacity
            saturation: root.gray ? Config.v.iconSaturation - 1 : 0
            maskEnabled: root.round
            maskSource: circle
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }
    }
}
