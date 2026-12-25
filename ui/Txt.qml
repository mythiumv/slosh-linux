import QtQuick
import qs.core

Text {
    property real size: 12
    property bool dim: false
    font.family: Config.v.font || Qt.application.font.family
    font.pixelSize: Math.round(size * Config.v.fontScale)
    color: dim ? Config.v.dimColor : Config.v.textColor
    elide: Text.ElideRight
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
}
