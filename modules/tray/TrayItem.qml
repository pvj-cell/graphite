import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Effects
import Quickshell.Services.SystemTray
Rectangle {
    id: root
    required property var theme
    required property var service
    required property var item
    required property var hostWindow
    signal activating()
    signal releaseFocus()
    width: 30; height: 30; radius: 6
    color: mouse.containsMouse ? theme.border : "transparent"
    Behavior on color { ColorAnimation { duration: 180 } }
    opacity: 0
    Component.onCompleted: opacity = 1
    Behavior on opacity { NumberAnimation { duration: 180 } }
    Image {
        id: iconImage
        anchors.centerIn: parent
        width: 16; height: 16
        source: root.item ? root.item.icon : ""
        sourceSize.width: 16; sourceSize.height: 16
        fillMode: Image.PreserveAspectFit
        layer.enabled: true
        layer.effect: MultiEffect { saturation: -1; colorization: 1; colorizationColor: root.theme.secondary }
    }
    Text { anchors.centerIn: parent; visible: iconImage.status !== Image.Ready; text: "•"; color: root.theme.secondary }
    Rectangle { anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 3; width: 5; height: 5; radius: 3; color: root.theme.foreground; visible: root.item && root.item.status === Status.NeedsAttention }
    Controls.ToolTip {
        id: tip
        parent: root
        popupType: Controls.Popup.Window
        visible: mouse.containsMouse && !mouse.pressed && !root.menuRequested && !customMenu.visible
        delay: 600
        timeout: 4000
        padding: 7
        text: root.item ? (root.item.title || root.item.tooltipTitle || root.item.id) : ""
        contentItem: Text {
            text: tip.text; textFormat: Text.PlainText
            color: root.theme.foreground
            font.family: root.theme.monoFamily; font.pixelSize: 11
        }
        background: Rectangle {
            color: root.theme.background; radius: 6
            border.color: root.theme.border; border.width: 1
        }
    }
    TrayMenu { id: customMenu; theme: root.theme; parent: root; x: 0; y: root.height + 4; onClosed: { root.menuRequested = false; if (customMenu.escapeDismissed) root.releaseFocus() } }
    property bool menuRequested: false
    MouseArea {
        id: mouse
        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onExited: root.menuRequested = false



        onClicked: event => {

            const app = root.item
            if (!app) return
            if (event.button === Qt.LeftButton && (event.modifiers & Qt.ShiftModifier)) { root.releaseFocus(); root.service.toggle(app); return }
            if (event.button === Qt.RightButton || (event.button === Qt.LeftButton && app.onlyMenu)) {
                if (app.hasMenu) { root.menuRequested = true; customMenu.menuHandle = app.menu; customMenu.open() }
            } else {
                if (event.button === Qt.MiddleButton) app.secondaryActivate()
                else {
                    app.activate()
                    root.service.requestActivation(app)
                }
                root.activating()
            }
        }
        onWheel: event => { if (root.item) root.item.scroll(event.angleDelta.y || event.angleDelta.x, event.angleDelta.x !== 0 && event.angleDelta.y === 0) }
    }
}
