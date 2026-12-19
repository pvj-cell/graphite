import QtQuick
Rectangle {
    id: root
    required property var theme
    required property string heading
    required property string valueText
    required property string subtitle
    property alias details: detail.data
    color: theme.surface; radius: theme.radius; clip: true
    Text { x:12; y:10; width:parent.width-24; text:root.heading; color:root.theme.secondary; font.family:root.theme.monoFamily; font.pixelSize:12; elide:Text.ElideRight }
    Text { x:12; y:32; width:parent.width-24; text:root.valueText; color:root.theme.foreground; font.family:root.theme.monoFamily; font.pixelSize:25; fontSizeMode:Text.HorizontalFit; minimumPixelSize:16 }
    Text { x:12; y:65; width:parent.width-24; text:root.subtitle; color:root.theme.muted; font.family:root.theme.monoFamily; font.pixelSize:10; elide:Text.ElideRight }
    Item { id:detail; anchors { left:parent.left; right:parent.right; top:parent.top; bottom:parent.bottom; leftMargin:12; rightMargin:12; topMargin:86; bottomMargin:10 } }
}
