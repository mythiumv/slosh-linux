import QtQuick
import qs.core
import qs.services
import qs.ui

Sheet {
    id: root
    name: "clipboard"
    typing: true
    function look() { return { open: open }; }
}
