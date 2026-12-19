import QtQuick
import "../../components"
Item {
    id: root
    required property var theme
    required property var service
    required property var hostWindow
    property bool popupOpen: false
    signal releaseFocus()
    signal togglePopup()
    signal activating()
    width: service.items.length ? row.width + 12 : 0
    height: theme.barHeight
    visible: width > 0
    clip: true
    Behavior on width { NumberAnimation { duration: 180 } }
    Rectangle { anchors.fill: parent; radius: root.theme.radius; color: root.theme.background; border.color: root.theme.border; border.width: 1 }
    ListModel { id: pinnedModel }
    function syncPinned() {
        const desired = service.pinned
        for (let i = pinnedModel.count - 1; i >= 0; --i) {
            if (!desired.some(item => item === pinnedModel.get(i).trayObject))
                pinnedModel.remove(i)
        }
        for (let i = 0; i < desired.length; ++i) {
            let found = -1
            for (let j = i; j < pinnedModel.count; ++j) {
                if (pinnedModel.get(j).trayObject === desired[i]) { found = j; break }
            }
            if (found < 0) pinnedModel.insert(i, {trayObject: desired[i]})
            else if (found !== i) pinnedModel.move(found, i, 1)
        }
    }
    Component.onCompleted: syncPinned()
    Connections { target: root.service; function onPinnedChanged() { root.syncPinned() } }
    Row {
        id: row
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        move: Transition { NumberAnimation { properties: "x"; duration: 180; easing.type: Easing.InOutCubic } }
        spacing: 2
        height: 30
        Rectangle {
            width: 24; height: 26; radius: 6
            anchors.verticalCenter: parent.verticalCenter
            visible: root.service.hidden.length > 0
            color: arrowHover.hovered && !root.popupOpen ? root.theme.border : "transparent"
            Behavior on color { ColorAnimation { duration: 180 } }
            Canvas {
                anchors.centerIn: parent
                width: 12; height: 8
                property color strokeColor: root.theme.foreground
                onStrokeColorChanged: requestPaint()
                onVisibleChanged: if (visible) requestPaint()
                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    ctx.strokeStyle = strokeColor
                    ctx.lineWidth = 1.5; ctx.lineCap = "round"; ctx.lineJoin = "round"
                    ctx.beginPath(); ctx.moveTo(2, 2); ctx.lineTo(6, 6); ctx.lineTo(10, 2); ctx.stroke()
                }
            }
            HoverHandler { id: arrowHover }
            MouseArea { id: arrowMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.togglePopup() }
        }
        Repeater {
            model: pinnedModel
            TrayItem { required property var trayObject; item: trayObject; theme: root.theme; service: root.service; hostWindow: root.hostWindow; onActivating: root.activating(); onReleaseFocus: root.releaseFocus() }
        }
    }
}
