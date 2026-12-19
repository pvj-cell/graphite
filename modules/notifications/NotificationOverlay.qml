import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root
    required property var theme
    required property var service
    screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
    anchors { right: true; top: true }
    margins { right: 16; top: root.theme.barMargin + root.theme.barHeight + 16 }
    implicitWidth: 320
    implicitHeight: Math.max(1, stack.implicitHeight)
    exclusiveZone: -1
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: "transparent"
    visible: toastRepeater.count > 0
    Column {
        id: stack
        width: root.implicitWidth
        spacing: 8
        Repeater {
            id: toastRepeater
            model: root.service.live
            delegate: NotificationToast {
                required property var modelData
                required property int index
                width: stack.width
                theme: root.theme
                notification: modelData
                service: root.service
                visible: index < 3
                activeToast: index < 3
            }
        }
    }
}
