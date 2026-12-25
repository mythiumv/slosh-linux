import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.core

IconImage {
    property real size: 18
    implicitSize: size
    opacity: Config.v.iconOpacity
    layer.enabled: Config.v.grayscale && Config.v.iconSaturation < 1
    layer.effect: MultiEffect { saturation: Config.v.iconSaturation - 1 }
}
