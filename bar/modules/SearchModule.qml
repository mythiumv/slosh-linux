import QtQuick
import qs.core
import qs.services
import qs.ui
import qs.bar

// The search bar. A side bar only has room for its icon, so there the search
// bar itself opens in the panel.
Target {
    id: root
    readonly property bool active: Search.open && Ui.screen === bar.screen
    readonly property string monitor: bar.screen?.name ?? ""
    readonly property bool inBar: !bar.upright
    place: "search"
    custom: true
    blobbed: !inBar || Config.v.searchBlob
    property real drawn: implicitWidth      // Its width right now; the pill animates it
    // How much of it the blob covers. The blob then is its background.
    readonly property real covered: {
        if (!inBar || !blobbed || bar.blobTo <= bar.blobFrom) return 0;
        const r = bar.rangeOf(root);
        return r ? Math.max(0, Math.min((Math.min(bar.blobTo, r.b) - Math.max(bar.blobFrom, r.a)) / (r.b - r.a), 1)) : 0;
    }
    tip: inBar ? "" : "Search"
    implicitWidth: inBar ? field.implicitWidth : 28
    implicitHeight: inBar ? Config.v.thickness - 10 : 28
    onGesture: name => {
        if (name === "right") Ui.openSettings("apps");
        else if (name === "left" && !active) Ui.toggle("search", bar, middle());
    }
    function middleAtRest() { const r = bar.rangeOf(root); return r ? (r.a + r.b) / 2 : middle(); }
    onActiveChanged: {
        bar.typing = active && inBar;
        if (active) Ui.along = middleAtRest();
    }
    Component.onCompleted: if (inBar) Search.bars = Search.bars.concat([monitor])
    Component.onDestruction: {
        if (inBar) { const l = Search.bars.slice(), i = l.indexOf(monitor); if (i >= 0) l.splice(i, 1); Search.bars = l; }
        if (active) Ui.sheet = "";
        bar.typing = false;
    }
    SearchBar {
        id: field
        visible: root.inBar
        height: root.implicitHeight
        width: root.drawn
        covered: root.covered
        blobbed: root.blobbed
        active: root.active && root.inBar
        rest: Config.v.searchWidth
        wide: Config.v.searchWidth + Config.v.searchGrow
        onPressed: if (!root.active) root.fire("left")
        onClosed: Ui.sheet = ""
    }
    Glyph { visible: !root.inBar; anchors.centerIn: parent; source: "search-symbolic"; size: 18; scale: root.grow }
}
