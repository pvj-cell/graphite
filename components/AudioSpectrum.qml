import QtQuick

Item {
    id: root
    required property var theme
    property var values: [] // Normalized real spectrum values, 0..1; empty without a valid frame.
    readonly property int barCount: 48
    implicitHeight: 44
    readonly property bool hasFrame: values !== null && values !== undefined && values.length === barCount

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width; height: 1; color: root.theme.border
        visible: !root.hasFrame
    }
    Repeater {
        model: root.barCount
        delegate: Rectangle {
            required property int index
            readonly property real sample: root.hasFrame && Number.isFinite(Number(root.values[index])) ? Math.max(0, Math.min(1, Number(root.values[index]))) : 0
            x: index * root.width / root.barCount + 1
            width: Math.max(0, root.width / root.barCount - 2)
            height: sample * root.height
            y: (root.height - height) / 2
            radius: Math.min(3, height / 2, width / 2)
            color: root.theme.muted
            visible: root.hasFrame && height > 0
        }
    }
}
