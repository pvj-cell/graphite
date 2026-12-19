import QtQuick
import Quickshell
Item {
    id: root
    required property var theme
    required property var service
    component Label: Text { color: root.theme.foreground; font.family: root.theme.monoFamily; font.pixelSize: 12; textFormat: Text.PlainText }
    Column {
        id: header
        width: parent.width; spacing: 8
        Item {
            width: parent.width; height: 34
            Label { x: 2; text: "Notifications"; font.pixelSize: 14 }
            Label { x: 2; anchors.bottom: parent.bottom; text: root.service.history.length + " notifications"; color: root.theme.muted; font.pixelSize: 11 }
            Rectangle {
                anchors.right: parent.right; width: 100; height: 30; radius: 7; color: clearMouse.containsMouse ? root.theme.elevated : root.theme.surface; border.color: root.theme.border
                Label { anchors.centerIn: parent; text: "Clear all" }
                MouseArea { id: clearMouse; anchors.fill: parent; hoverEnabled: true; enabled: root.service.ready && root.service.history.length > 0; onClicked: root.service.clear() }
            }
        }
        Rectangle {
            width: parent.width; height: 60; radius: root.theme.radius; color: root.theme.surface; border.color: root.theme.border
            Label { x: 12; y: 12; text: "󰖔  Do Not Disturb" }
            Label { x: 12; y: 33; text: root.service.dnd ? "Notifications are silenced" : "Notifications appear normally"; color: root.theme.muted; font.pixelSize: 11 }
            Rectangle {
                anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; width: 36; height: 20; radius: 10; color: root.service.dnd ? root.theme.foreground : root.theme.border
                Rectangle { x: root.service.dnd ? 19 : 3; y: 3; width: 14; height: 14; radius: 7; color: root.service.dnd ? root.theme.background : root.theme.muted; Behavior on x { NumberAnimation { duration: 180 } } }
            }
            MouseArea { anchors.fill: parent; enabled: root.service.ready; cursorShape: Qt.PointingHandCursor; onClicked: root.service.toggleDnd() }
        }
        Label { x: 2; text: root.service.storageError || "RECENT"; color: root.theme.muted; font.pixelSize: 11 }
    }
    ListView {
        anchors { top: header.bottom; topMargin: 8; bottom: parent.bottom; left: parent.left; right: parent.right }
        clip: true; spacing: 8; model: root.service.history
        delegate: Rectangle {
            required property var modelData
            width: ListView.view.width; height: content.implicitHeight + 24; radius: root.theme.radius; color: cardMouse.containsMouse && cardMouse.enabled ? root.theme.elevated : root.theme.surface; border.color: root.theme.border
            Behavior on color { ColorAnimation { duration: 180 } }
            MouseArea {
                id: cardMouse
                anchors.fill: parent
                hoverEnabled: true
                enabled: root.service.canOpen(modelData)
                cursorShape: Qt.PointingHandCursor
                onClicked: root.service.openEntry(modelData)
            }
            Column {
                id: content; x: 12; y: 12; width: parent.width - 24; spacing: 6
                Item {
                    width: parent.width; height: 28
                    NotificationAppIcon { id: icon; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; theme: root.theme; iconName: String(modelData.icon || "") }
                    Label { anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.leftMargin: 24; anchors.right: stamp.left; anchors.rightMargin: 8; text: modelData.app; elide: Text.ElideRight; color: root.theme.muted }
                    Label { id: stamp; anchors.verticalCenter: parent.verticalCenter; anchors.right: close.left; anchors.rightMargin: 10; text: Qt.formatDateTime(new Date(modelData.time), "dd MMM HH:mm"); color: root.theme.muted; font.pixelSize: 10 }
                    Rectangle { id: close; anchors.right: parent.right; width: 28; height: 28; radius: 6; color: closeMouse.containsMouse ? root.theme.elevated : "transparent"; Label { anchors.centerIn: parent; text: "×"; font.pixelSize: 16 } MouseArea { id: closeMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.service.remove(modelData.key) } }
                }
                Label { width: parent.width; text: modelData.summary; font.bold: true; wrapMode: Text.Wrap }
                Label { width: parent.width; text: modelData.body; visible: text.length > 0; wrapMode: Text.Wrap; color: root.theme.secondary }
            }
        }
    }
    Label { anchors.centerIn: parent; visible: root.service.history.length === 0; text: "No notifications\nYou're all caught up"; horizontalAlignment: Text.AlignHCenter; color: root.theme.muted }
}
