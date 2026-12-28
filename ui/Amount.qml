import QtQuick
import qs.core

// A slider's number, on a pill of its own so it reads the same whatever the slider's fill covers
Rectangle {
    property alias text: words.text
    property alias size: words.size
    implicitWidth: words.implicitWidth + 18
    implicitHeight: words.implicitHeight + 8
    radius: height / 2
    color: Qt.alpha(Config.v.pillColor, 1)
    visible: text !== ""
    Txt { id: words; anchors.centerIn: parent; font.weight: Font.DemiBold; font.features: ({ tnum: 1 }) }
}
