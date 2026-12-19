import QtQuick
Rectangle {
    id: root
    required property var theme
    property string glyph: ""
    property string caption: ""
    property string detail: ""
    property string trailing: ""
    property bool active: false
    property bool available: true
    signal clicked()
    height: 52; radius: 10
    color: active ? theme.border : mouse.containsMouse ? theme.elevated : theme.surface
    opacity: available ? 1 : 0.5
    Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: root.glyph; color: root.theme.foreground; font.family: root.theme.monoFamily; font.pixelSize: 18 }
    Column { x: 40; width: Math.max(0, parent.width - (root.trailing.length > 0 ? 92 : 50)); anchors.verticalCenter: parent.verticalCenter; spacing: 3
        Text { width: parent.width; elide: Text.ElideRight; text: root.caption; color: root.theme.foreground; font.family: root.theme.fontFamily; font.pixelSize: 12 }
        Text { width: parent.width; elide: Text.ElideRight; text: root.detail; color: root.theme.muted; font.family: root.theme.fontFamily; font.pixelSize: 11 }
    }
    Text { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; visible: root.trailing.length > 0; text: root.trailing; color: root.theme.foreground; font.family: root.theme.monoFamily; font.pixelSize: 12 }
    MouseArea { id: mouse; anchors.fill: parent; enabled: root.available; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
