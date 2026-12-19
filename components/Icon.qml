import QtQuick
import QtQuick.Effects

Item {
    id: root
    required property string name
    property color ink: "#b5b5b5"
    property int iconSize: 16
    implicitWidth: 20
    implicitHeight: 20
    Image {
        id: sourceImage
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        source: Qt.resolvedUrl("../assets/icons/" + root.name + ".svg")
        sourceSize.width: root.iconSize * 2
        sourceSize.height: root.iconSize * 2
        fillMode: Image.PreserveAspectFit
        visible: false
    }
    MultiEffect {
        anchors.fill: sourceImage
        source: sourceImage
        colorization: 1.0
        colorizationColor: root.ink
    }
}
