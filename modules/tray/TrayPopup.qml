import QtQuick
import Quickshell
PopupWindow {
    id: root
    required property var theme
    required property var service
    signal activating()
    visible: false
    grabFocus: true
    color: "transparent"
    property int displayedCount: 0
    property int sessionCapacity: 3
    readonly property int columnCount: Math.max(1, Math.min(3, sessionCapacity))
    implicitWidth: 12 + columnCount * 30
    implicitHeight: 12 + Math.max(1, Math.ceil(sessionCapacity / 3)) * 30
    readonly property int visibleColumns: Math.max(1, Math.min(columnCount, displayedCount))
    readonly property int visibleRows: Math.max(1, Math.ceil(displayedCount / columnCount))
    property bool animateGeometry: false
    mask: Region { item: body }
    ListModel { id: hiddenModel }
    function syncHidden() {
        const desired = service.hidden
        for (let i = hiddenModel.count - 1; i >= 0; --i) {
            if (!desired.some(item => item === hiddenModel.get(i).trayObject))
                hiddenModel.remove(i)
        }
        for (let i = 0; i < desired.length; ++i) {
            let found = -1
            for (let j = i; j < hiddenModel.count; ++j) {
                if (hiddenModel.get(j).trayObject === desired[i]) { found = j; break }
            }
            if (found < 0) hiddenModel.insert(i, {trayObject: desired[i]})
            else if (found !== i) hiddenModel.move(found, i, 1)
        }
        displayedCount = hiddenModel.count

    }
    Component.onCompleted: syncHidden()
    onVisibleChanged: {
        if (visible) {
            body.opacity = 0
            appear.restart()
            animateGeometry = true
        } else {
            animateGeometry = false
            appear.stop()
        }

    }
    NumberAnimation { id: appear; target: body; property: "opacity"; to: 1; duration: 180 }
    Rectangle {
        id: body
        anchors.top: parent.top
        anchors.right: parent.right
        width: Math.min(root.implicitWidth, 12 + root.visibleColumns * 30)
        height: Math.min(root.implicitHeight, 12 + root.visibleRows * 30)
        clip: true
        radius: root.theme.radius
        color: root.theme.background
        border.color: root.theme.border
        border.width: 1
        Behavior on width {
            enabled: root.animateGeometry
            NumberAnimation { duration: 180; easing.type: Easing.InOutCubic }
        }
        Behavior on height {
            enabled: root.animateGeometry
            NumberAnimation { duration: 180; easing.type: Easing.InOutCubic }
        }
        Grid {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 6
            columns: root.columnCount
            Repeater {
                model: hiddenModel
                TrayItem { required property var trayObject; item: trayObject; theme: root.theme; service: root.service; hostWindow: root; onActivating: root.activating() }
            }
        }
    }
    Connections { target: root.service; function onHiddenChanged() { if (!root.service.hidden.length || root.service.hidden.length > root.sessionCapacity) root.visible = false; root.syncHidden() } }
}
