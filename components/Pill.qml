import QtQuick
Rectangle {
    id: root
    required property var theme
    property bool interactive: false
    signal clicked()
    property alias content: body.data
    implicitWidth: body.implicitWidth + 24
    implicitHeight: theme.barHeight
    radius: theme.radius
    border.width: 1
    border.color: theme.border
    color: mouse.containsMouse && interactive ? theme.surface : theme.background
    Behavior on color { ColorAnimation { duration: 180 } }
    Row { id: body; anchors.centerIn: parent; spacing: 8 }
    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: root.interactive
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
