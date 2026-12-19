import QtQuick
import Quickshell
Item {
    id: root
    required property var theme
    property string iconName: ""
    implicitWidth: 16
    implicitHeight: 16
    Image {
        id: image
        anchors.fill: parent
        source: root.iconName && root.iconName !== "undefined" && root.iconName !== "null" ? (root.iconName.startsWith("/") ? "file://" + root.iconName : root.iconName.startsWith("file:") ? root.iconName : Quickshell.iconPath(root.iconName, true)) : ""
        fillMode: Image.PreserveAspectFit
        visible: status === Image.Ready
    }
    Canvas {
        anchors.fill: parent
        visible: !image.visible
        property color ink: root.theme.muted
        onInkChanged: requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onPaint: {
            const c = getContext("2d")
            c.clearRect(0, 0, width, height)
            c.save()
            c.scale(width / 20, height / 20)
            c.strokeStyle = ink
            c.lineWidth = 1.5
            c.lineCap = "round"
            c.lineJoin = "round"
            c.beginPath()
            c.moveTo(3, 15); c.lineTo(5, 12); c.lineTo(5, 8)
            c.bezierCurveTo(5, 1, 15, 1, 15, 8)
            c.lineTo(15, 12); c.lineTo(17, 15); c.closePath(); c.stroke()
            c.beginPath(); c.moveTo(8, 17); c.quadraticCurveTo(10, 20, 12, 17); c.stroke()
            c.restore()
        }
    }
}
