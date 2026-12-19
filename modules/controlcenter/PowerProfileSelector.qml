import QtQuick
import QtQuick.Controls as Controls
import Quickshell.Io

Rectangle {
    id: root

    required property var theme
    property string battery: "—"
    property string batteryStatus: ""
    property bool expanded: false
    property string activeProfile: ""
    property string requestedProfile: ""
    property string errorText: ""
    property bool switching: false
    property bool ready: false

    readonly property bool busy:
        readProfile.running || writeProfile.running || switching

    readonly property var profiles: [
        { key: "power-saver", label: "Power Saver", glyph: "󰌪" },
        { key: "balanced", label: "Balanced", glyph: "󰾅" },
        { key: "performance", label: "Performance", glyph: "󰓅" }
    ]

    height: 52
    radius: 12
    clip: true
    color: theme.surface

    function close() {
        expanded = false
        ready = false
        if (profileMenu.visible)
            profileMenu.close()
    }

    function toggle() {
        if (expanded) {
            close()
            return
        }

        expanded = true
        errorText = ""
        ready = false

        profileMenu.open()

        if (!busy)
            readProfile.running = true
    }

    function selectProfile(key) {
        if (busy || !ready) return

        if (key === activeProfile) {
            close()
            return
        }

        if (!profiles.some(p => p.key === key))
            return

        requestedProfile = key
        errorText = ""
        switching = true
        writeProfile.command = [
            "/usr/bin/timeout", "5s",
            "/usr/bin/powerprofilesctl", "set", key
        ]
        writeProfile.running = true
    }

    Process {
        id: readProfile

        command: [
            "/usr/bin/timeout", "5s",
            "/usr/bin/powerprofilesctl", "get"
        ]

        stdout: StdioCollector { id: profileOutput }

        onExited: (code, status) => {
            const value = profileOutput.text.trim()
            const valid = code === 0 &&
                root.profiles.some(p => p.key === value)

            root.ready = valid

            if (valid) {
                root.activeProfile = value

                if (root.switching) {
                    if (value === root.requestedProfile) {
                        root.close()
                    } else {
                        root.errorText = "Profile unchanged"
                    }
                }
            } else {
                root.activeProfile = ""
                root.errorText = "Power profiles unavailable"
            }

            root.switching = false
            root.requestedProfile = ""
        }
    }

    Process {
        id: writeProfile

        onExited: (code, status) => {
            if (code !== 0) {
                root.errorText = "Profile change failed"
                root.switching = false
                root.requestedProfile = ""
            }

            readProfile.running = true
        }
    }

    Rectangle {
        id: header
        width: parent.width
        height: 52
        radius: 12

        color: root.expanded || headerMouse.containsMouse
            ? root.theme.border : root.theme.surface

        Text {
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            text: "󰁹  Battery · " + root.batteryStatus
            color: root.theme.foreground
            font.family: root.theme.monoFamily
            font.pixelSize: 12
        }

        Text {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: root.battery
            color: root.theme.foreground
            font.family: root.theme.fontFamily
            font.pixelSize: 12
        }

        MouseArea {
            id: headerMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggle()
        }
    }

    Controls.Popup {
        id: profileMenu

        parent: root
        popupType: Controls.Popup.Window

        width: 200
        height: 100
        x: root.width - width
        y: root.height + 4

        padding: 6
        focus: true

        closePolicy: Controls.Popup.CloseOnEscape |
                     Controls.Popup.CloseOnPressOutsideParent

        onAboutToHide: {
            root.expanded = false
            root.ready = false
        }

        background: Rectangle {
            color: root.theme.background
            radius: 10
            border.color: root.theme.border
            border.width: 1
        }

        enter: Transition {
            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1
                duration: root.theme.animationDuration
            }
        }

        exit: Transition {
            NumberAnimation {
                property: "opacity"
                from: 1
                to: 0
                duration: 120
            }
        }

        contentItem: Item {
            Column {
                id: options
                width: parent.width
                spacing: 2
                visible: root.errorText === ""

        Repeater {
            model: root.profiles

            delegate: Rectangle {
                id: row

                required property var modelData

                width: options.width
                height: 28
                radius: 6

                readonly property bool selected:
                    root.ready &&
                    root.activeProfile === modelData.key

                color: selected ? root.theme.border
                    : optionMouse.enabled && optionMouse.containsMouse
                        ? root.theme.elevated : "transparent"

                Behavior on color {
                    ColorAnimation {
                        duration: root.theme.animationDuration
                    }
                }

                opacity: root.ready && !root.busy ? 1 : 0.5

                Text {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.glyph
                    color: root.theme.foreground
                    font.family: root.theme.monoFamily
                    font.pixelSize: 15
                }

                Text {
                    x: 36
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.label
                    color: root.theme.foreground
                    font.family: root.theme.fontFamily
                    font.pixelSize: 12
                }

                MouseArea {
                    id: optionMouse
                    anchors.fill: parent
                    enabled: root.expanded &&
                        root.ready && !root.busy
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selectProfile(row.modelData.key)
                }
            }
        }

            }

            Text {
                visible: root.errorText !== ""
                anchors.centerIn: parent
                width: parent.width - 12
                text: root.errorText + "\nClick Battery to reopen."
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                color: root.theme.muted
                font.family: root.theme.fontFamily
                font.pixelSize: 11
            }
        }
    }
}
