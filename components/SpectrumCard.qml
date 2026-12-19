import QtQuick

Rectangle {
    id: root
    required property var theme
    property alias values: spectrum.values
    implicitHeight: 58
    radius: theme.radius
    color: theme.surface
    border.color: theme.border
    AudioSpectrum {
        id: spectrum
        anchors { left: parent.left; right: parent.right; margins: 12; verticalCenter: parent.verticalCenter }
        theme: root.theme
        height: Math.max(0, Math.min(44, root.height - 14))
    }
}
