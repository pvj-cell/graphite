import QtQuick
Item {
    id: root
    required property var theme
    property int current: 0
    signal selected(int index)
    height: 48
    Row {
        anchors.fill: parent
        Repeater {
            model: [{name:"Overview", glyph:"󰕰"}, {name:"Media",glyph:"󰎆"}, {name:"System",glyph:"󰓅"}, {name:"Notifications",glyph:"󰂚"}, {name:"Settings",glyph:"󰒓"}]
            delegate: Item {
                required property int index
                required property var modelData
                width: root.width / 5; height: root.height
                Column {
                    anchors.horizontalCenter: parent.horizontalCenter; spacing: 3
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.glyph; font.family: root.theme.monoFamily; font.pixelSize: 19; color: index === root.current || mouse.containsMouse ? root.theme.foreground : root.theme.muted }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; font.family: root.theme.monoFamily; font.pixelSize: 11; color: index === root.current || mouse.containsMouse ? root.theme.foreground : root.theme.muted }
                }
                MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.selected(index) }
            }
        }
    }
    Rectangle { width: root.width / 5 * 0.68; height: 2; radius: 1; y: root.height - 2; x: root.width / 5 * (root.current + 0.16); color: root.theme.foreground; Behavior on x { NumberAnimation { duration: root.theme.animationDuration; easing.type: Easing.OutCubic } } }
}
