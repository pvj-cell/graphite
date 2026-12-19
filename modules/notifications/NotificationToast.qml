import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Rectangle {
    id: root
    required property var theme
    required property var notification
    required property var service
    property bool activeToast: false
    property bool closing: false
    readonly property bool compactVesktop: notification ? /vesktop/i.test(String(notification.appName || "")) : false
    property real remaining: timeout
    readonly property real timeout: notification ? (notification.expireTimeout === 0 || notification.urgency === NotificationUrgency.Critical ? 0 : notification.expireTimeout > 0 ? Math.min(notification.expireTimeout, 2500) : 2500) : 0
    implicitHeight: content.implicitHeight + 24
    height: implicitHeight
    radius: theme.radius
    color: theme.surface
    border.width: 1
    border.color: theme.border
    opacity: 0
    function closeToast(expired) {
        if (closing) return
        closing = true
        fadeOut.expired = expired
        fadeOut.start()
    }
    onActiveToastChanged: {
        if (activeToast) { remaining = timeout; fadeIn.restart() }
    }
    onTimeoutChanged: remaining = timeout
    Component.onCompleted: { if (activeToast) fadeIn.start() }
    NumberAnimation { id: fadeIn; target: root; property: "opacity"; from: 0; to: 1; duration: 180 }
    SequentialAnimation {
        id: fadeOut
        property bool expired: false
        NumberAnimation { target: root; property: "opacity"; to: 0; duration: 180 }
        ScriptAction { script: { if (root.notification) { if (fadeOut.expired) root.service.hideToast(root.notification); else root.notification.dismiss() } } }
    }
    HoverHandler { id: hover }
    Timer {
        interval: 100
        repeat: true
        running: root.activeToast && !root.closing && !hover.hovered && root.timeout > 0
        onTriggered: { root.remaining = Math.max(0, root.remaining - interval); if (root.remaining === 0) root.closeToast(true) }
    }
    Column {
        id: content
        x: 12; y: 12
        width: parent.width - 24
        spacing: 8
        Item {
            width: parent.width
            height: 20
            NotificationAppIcon {
                id: appIcon
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 16; height: 16
                theme: root.theme
                iconName: root.notification ? String(root.notification.appIcon || "") : ""
            }
            Text {
                anchors.left: parent.left
                anchors.leftMargin: 24
                anchors.right: closeButton.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: root.notification ? root.notification.appName : ""
                color: root.theme.muted; font.family: root.theme.fontFamily; font.pixelSize: 11
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
            Rectangle {
                id: closeButton
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 20; height: 20; radius: 5
                color: closeMouse.containsMouse ? root.theme.elevated : "transparent"
                Text { anchors.centerIn: parent; text: "×"; color: root.theme.foreground; font.pixelSize: 16 }
                MouseArea { id: closeMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.closeToast(false) }
            }
        }
        Row {
            width: parent.width
            spacing: 8
            Image {
                id: avatar
                width: 40; height: 40
                source: root.compactVesktop && root.notification ? root.notification.image : ""
                visible: root.compactVesktop && status === Image.Ready
                fillMode: Image.PreserveAspectFit
                anchors.verticalCenter: parent.verticalCenter
            }
            Column {
                width: parent.width - (avatar.visible ? avatar.width + parent.spacing : 0)
                spacing: 4
                Text {
                    width: parent.width
                    text: root.notification ? root.notification.summary : ""
                    color: root.theme.foreground; font.family: root.theme.fontFamily; font.pixelSize: 13; font.bold: true
                    wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; textFormat: Text.PlainText
                }
                Text {
                    width: parent.width
                    text: root.notification ? root.notification.body : ""
                    visible: root.compactVesktop && text.length > 0
                    color: root.theme.secondary; font.family: root.theme.fontFamily; font.pixelSize: 12
                    wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight; textFormat: Text.PlainText
                }
            }
        }
        Image {
            width: parent.width; height: visible ? 100 : 0
            source: {
                if (!root.notification || root.compactVesktop) return ""
                const hints = root.notification.hints || ({})
                const path = String(hints["image-path"] || hints["image_path"] || "")
                // Theme icon names are not full-size notification images.
                if (path && !path.startsWith("/") && !path.startsWith("file:")) return ""
                return root.notification.image
            }
            fillMode: Image.PreserveAspectFit
            visible: !root.compactVesktop && status === Image.Ready
        }
        Text {
            width: parent.width
            text: root.notification ? root.notification.body : ""
            visible: !root.compactVesktop && text.length > 0
            color: root.theme.secondary; font.family: root.theme.fontFamily; font.pixelSize: 12
            wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight; textFormat: Text.PlainText
        }
        Repeater {
            model: root.notification ? root.notification.actions : []
            delegate: Rectangle {
                required property var modelData
                width: content.width; height: 28; radius: 6
                color: actionMouse.containsMouse ? root.theme.border : root.theme.elevated
                Text { anchors.centerIn: parent; width: parent.width - 12; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: modelData.text || "Open"; textFormat: Text.PlainText; color: root.theme.foreground; font.family: root.theme.fontFamily; font.pixelSize: 11 }
                MouseArea { id: actionMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.service.invokeAction(root.notification, modelData) }
            }
        }
        Rectangle {
            width: parent.width; height: 2; radius: 1; color: root.theme.border
            visible: root.timeout > 0
            Rectangle { width: parent.width * Math.max(0, Math.min(1, root.remaining / Math.max(1, root.timeout))); height: 2; radius: 1; color: root.theme.muted; Behavior on width { NumberAnimation { duration: 100 } } }
        }
    }
}
