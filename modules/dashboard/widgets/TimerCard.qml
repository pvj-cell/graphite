import QtQuick
import "../../../components"

Rectangle {
    id: root

    required property var theme
    property var service: null

    property bool editing: false
    property bool invalidInput: false

    readonly property bool editable:
        service !== null && service.editable

    radius: theme.radius
    color: theme.surface
    border.color: theme.border
    border.width: 1

    function beginEdit(): void {
        if (!editable)
            return

        invalidInput = false
        durationInput.text = String(service.totalSeconds / 60)
        editing = true
        durationInput.forceActiveFocus()
        durationInput.selectAll()
    }

    function cancelEdit(): void {
        editing = false
        invalidInput = false
        durationInput.focus = false
    }

    function commitEdit(): bool {
        if (!editing)
            return true

        if (!service || !service.setDuration(durationInput.text)) {
            invalidInput = true
            return false
        }

        cancelEdit()
        return true
    }

    onEditableChanged: {
        if (!editable)
            cancelEdit()
    }

    onVisibleChanged: {
        if (!visible)
            cancelEdit()
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5

        Text {
            text: root.service
                ? root.service.remainingText : "00:00"

            color: root.theme.foreground
            font.family: root.theme.monoFamily
            font.pixelSize: 15
        }

        Text {
            text: "/"
            color: root.theme.muted
            font.family: root.theme.monoFamily
            font.pixelSize: 15
        }

        Item {
            width: root.editing ? 36 : totalLabel.implicitWidth
            height: totalLabel.implicitHeight

            Text {
                id: totalLabel

                text: root.service
                    ? root.service.totalText : "00:00"

                visible: !root.editing
                color: totalMouse.containsMouse
                    && root.editable
                    ? root.theme.foreground
                    : root.theme.muted

                font.family: root.theme.monoFamily
                font.pixelSize: 15
            }

            MouseArea {
                id: totalMouse
                anchors.fill: parent
                enabled: root.editable && !root.editing
                hoverEnabled: true
                cursorShape: Qt.IBeamCursor
                onClicked: root.beginEdit()
            }

            TextInput {
                id: durationInput
                anchors.fill: parent
                visible: root.editing
                enabled: root.editing

                color: root.invalidInput
                    ? "#b76a65"
                    : root.theme.foreground

                font.family: root.theme.monoFamily
                font.pixelSize: 15

                selectionColor: root.theme.selected
                selectedTextColor: root.theme.selectedForeground
                maximumLength: 3
                inputMethodHints: Qt.ImhDigitsOnly
                selectByMouse: true
                clip: true

                onTextEdited: root.invalidInput = false
                onAccepted: root.commitEdit()
            }
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Rectangle {
            width: 25
            height: 25
            radius: 5
            color: playMouse.containsMouse
                ? root.theme.elevated : "transparent"

            Icon {
                anchors.centerIn: parent

                name: root.service && root.service.running
                    ? "timer/pause" : "media/play"

                iconSize: 18
                ink: root.theme.foreground
            }

            MouseArea {
                id: playMouse
                anchors.fill: parent
                enabled: root.service !== null
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                onClicked: {
                    if (root.commitEdit())
                        root.service.toggle()
                }
            }
        }

        Rectangle {
            width: 25
            height: 25
            radius: 5

            visible: root.service !== null
                && root.service.phase !== "idle"

            color: resetMouse.containsMouse
                ? root.theme.elevated : "transparent"

            Icon {
                anchors.centerIn: parent
                name: "timer/reset"
                iconSize: 18
                ink: root.theme.foreground
            }

            MouseArea {
                id: resetMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                onClicked: {
                    root.cancelEdit()
                    root.service.reset()
                }
            }
        }
    }
}
