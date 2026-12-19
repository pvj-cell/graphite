import QtQuick
Text {
    required property var theme
    color:theme.muted; font.family:theme.monoFamily; font.pixelSize:10; elide:Text.ElideRight
}
