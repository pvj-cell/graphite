import QtQuick
Rectangle {
    id: button
    required property var theme
    property string caption: ""
    signal clicked()
    width: parent ? parent.width : 0
    height: 36
    radius: 9
    color: hit.containsMouse ? theme.elevated : theme.surface
    Text {
        anchors.centerIn: parent
        width: Math.max(0, parent.width - 16)
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: button.caption
        color: button.theme.foreground
        font.family: button.theme.fontFamily
        font.pixelSize: 12
    }
    MouseArea {
        id: hit
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
