import QtQuick

Item {
    id: root
    required property var theme
    required property string iconName
    property bool primary: false
    property bool available: false
    property bool active: false
    signal clicked()

    width: 42
    height: 38
    opacity: available ? 1 : 0.35

    Rectangle {
        anchors.centerIn: parent
        width: 38
        height: 38
        radius: root.primary ? 19 : 6
        color: root.primary
            ? (hit.pressed ? root.theme.secondary : hit.containsMouse ? root.theme.selected : root.theme.foreground)
            : (hit.pressed || hit.containsMouse || root.active ? root.theme.elevated : root.theme.surface)
        Behavior on color {
            enabled: root.visible
            ColorAnimation { duration: 120; easing.type: Easing.OutCubic }
        }
    }
    Icon {
        anchors.centerIn: parent
        name: root.iconName
        iconSize: root.primary ? 22 : 18
        ink: root.primary ? root.theme.selectedForeground
            : root.active || hit.containsMouse ? root.theme.foreground : root.theme.secondary
        Behavior on ink {
            enabled: root.visible
            ColorAnimation { duration: 120; easing.type: Easing.OutCubic }
        }
    }
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 3
        width: 3
        height: 3
        radius: 1.5
        color: root.theme.foreground
        visible: root.active && root.available && !root.primary
    }
    MouseArea {
        id: hit
        anchors.fill: parent
        enabled: root.available
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor
        onClicked: if (root.available) root.clicked()
    }
}
