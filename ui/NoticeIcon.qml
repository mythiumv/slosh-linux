import QtQuick
import qs.services

// The picture a notification came with, or its app's icon
Item {
    id: root
    property var notice
    property real size: 36
    width: size; height: size
    Picture {
        size: root.size
        visible: photo.status !== Image.Ready
        source: Notices.named(root.notice) || Notices.icon(root.notice)
    }
    Image {
        id: photo
        anchors.fill: parent
        source: Notices.photo(root.notice)
        sourceSize: Qt.size(96, 96)
        fillMode: Image.PreserveAspectFit
        asynchronous: true
    }
}
