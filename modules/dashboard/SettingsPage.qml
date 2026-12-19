import QtQuick
import QtQuick.Effects
import Quickshell

Item {
    id: root
    required property var theme
    property string draftKey: theme.schemeKey
    readonly property var preview: theme.schemes.find(s => s.key === draftKey) || theme.schemes[0]
    onVisibleChanged: if (visible) draftKey = theme.schemeKey
    Connections {
        target: root.theme
        function onSchemeKeyChanged() { root.draftKey = root.theme.schemeKey }
    }
    Rectangle {
        id: choices
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        width: 262; radius: root.theme.radius; color: root.theme.surface
        Column {
            id: choiceColumn
            anchors { fill: parent; margins: 12 }
            spacing: 8
            Text { id: choiceHeading; text: "Color scheme"; color: root.theme.foreground; font.family: root.theme.monoFamily; font.pixelSize: 13 }
            Repeater {
                model: root.theme.schemes
                delegate: Rectangle {
                    id: choice
                    required property var modelData
                    width: choiceColumn.width
                    height: Math.max(54,
                        (choiceColumn.height
                        - choiceHeading.implicitHeight
                        - choiceColumn.spacing * root.theme.schemes.length)
                        / Math.max(1, root.theme.schemes.length))
                    radius: 7
                    color: root.theme.schemeKey === modelData.key ? root.theme.elevated : root.theme.background
                    border.color: root.draftKey === modelData.key ? root.theme.muted : root.theme.border
                    Text {
                        x: paletteRow.x; y: (choice.height - 54) / 2 + 3; text: choice.modelData.name
                        color: root.theme.foreground; font.family: root.theme.monoFamily; font.pixelSize: 12
                    }
                    Row {
                        id: paletteRow
                        x: 10; y: (choice.height - 54) / 2 + 28
                        width: choice.width - 20
                        spacing: 4
                        Repeater {
                            model: [choice.modelData.background, choice.modelData.surface, choice.modelData.elevated, choice.modelData.muted, choice.modelData.foreground]
                            delegate: Rectangle {
                                required property var modelData
                                width: (paletteRow.width - paletteRow.spacing * 4) / 5
                                height: 18; radius: 3; color: modelData; border.color: root.theme.border
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        enabled: root.theme.ready && !root.theme.applying
                        onClicked: root.draftKey = choice.modelData.key
                    }
                }
            }

        }
    }
    Rectangle {
        id: previewCard
        anchors { left: choices.right; leftMargin: 10; right: parent.right; top: parent.top; bottom: parent.bottom }
        radius: root.theme.radius; color: root.theme.surface
        Text {
            id: heading
            anchors { top: parent.top; left: parent.left; margins: 12 }
            text: "Preview / " + root.preview.name; color: root.theme.foreground
            font.family: root.theme.monoFamily; font.pixelSize: 13
        }
        Rectangle {
            id: sample
            anchors { top: heading.bottom; topMargin: 12; left: parent.left; right: parent.right; leftMargin: 12; rightMargin: 12; bottom: controls.top; bottomMargin: 12 }
            color: root.preview.background; border.color: root.preview.border; radius: 8
            Rectangle {
                id: sampleBar
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 10 }
                height: 26; radius: 6; color: root.preview.surface
                Row {
                    anchors.centerIn: parent
                    spacing: 24

                    Item {
                        width: 42
                        height: 26

                        Row {
                            anchors.centerIn: parent
                            spacing: 6

                            Rectangle {
                                width: 13; height: 6; radius: 3
                                color: root.preview.foreground
                            }

                            Rectangle {
                                width: 6; height: 6; radius: 3
                                color: root.preview.muted
                            }

                            Rectangle {
                                width: 6; height: 6; radius: 3
                                color: root.preview.muted
                            }
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Graphite"
                        font.family: root.theme.monoFamily
                        font.pixelSize: 11
                        color: root.preview.foreground
                    }

                    Item {
                        width: 42
                        height: 26

                        Text {
                            anchors.centerIn: parent
                            text: "◇"
                            font.family: root.theme.monoFamily
                            font.pixelSize: 11
                            color: root.preview.foreground
                        }
                    }
                }
            }
            Rectangle {
                id: sampleLeft
                anchors { top: sampleBar.bottom; topMargin: 10; left: parent.left; leftMargin: 10; bottom: parent.bottom; bottomMargin: 94 }
                width: (parent.width - 30) * 0.42; radius: 7; color: root.preview.surface
                Column {
                    anchors { fill: parent; margins: 10 }
                    spacing: 10
                    Text { text: "Resources"; font.family: root.theme.monoFamily; font.pixelSize: 11; color: root.preview.foreground }
                    Repeater {
                        model: ["CPU", "RAM", "Battery"]
                        delegate: Column {
                            required property string modelData
                            required property int index
                            width: sampleLeft.width - 20; spacing: 4
                            Text { text: modelData; font.family: root.theme.monoFamily; font.pixelSize: 10; color: root.preview.muted }
                            Rectangle { width: parent.width; height: 3; radius: 1; color: root.preview.border
                                Rectangle { width: parent.width * [0.27, 0.42, 0.71][index]; height: parent.height; radius: 1; color: root.preview.secondary }
                            }
                        }
                    }
                }
            }
            Rectangle {
                anchors { top: sampleLeft.top; bottom: sampleLeft.bottom; left: sampleLeft.right; leftMargin: 10; right: parent.right; rightMargin: 10 }
                color: root.preview.surface; radius: 7
                Column {
                    anchors.centerIn: parent; spacing: 10
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Overview"; color: root.preview.foreground; font.family: root.theme.monoFamily; font.pixelSize: 12 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "/\\_/\\\n( -.- )\n/ づ♡"; horizontalAlignment: Text.AlignHCenter; color: root.preview.muted; font.family: root.theme.monoFamily; font.pixelSize: 22 }
                }
            }
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
                height: 74; radius: 6; color: root.preview.surface; clip: true
                Image {
                    id: wallpaperPreview
                    anchors.fill: parent
                    source: "file://" + Quickshell.env("HOME") + "/.local/share/graphite/wallpapers/" + root.draftKey + ".jpg"
                    sourceSize.width: 480
                    sourceSize.height: 270
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false

                    layer.enabled: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: wallpaperMask
                        autoPaddingEnabled: false
                    }
                }

                Rectangle {
                    id: wallpaperMask
                    anchors.fill: parent
                    radius: parent.radius
                    color: "white"
                    antialiasing: true
                    visible: false
                    layer.enabled: true
                }

                Text {
                    anchors.centerIn: parent
                    visible: wallpaperPreview.status !== Image.Ready
                    text: wallpaperPreview.status === Image.Loading ? "Loading…" : "Wallpaper unavailable"
                    color: root.preview.muted; font.family: root.theme.monoFamily; font.pixelSize: 11
                }
            }
        }
        Row {
            id: controls
            anchors { bottom: parent.bottom; right: parent.right; margins: 12 }
            spacing: 8
            Repeater {
                model: ["Cancel", "Apply"]
                delegate: Rectangle {
                    id: action
                    required property string modelData
                    readonly property bool available: root.theme.ready && !root.theme.applying && root.draftKey !== root.theme.schemeKey
                    width: 76; height: 30; radius: 6
                    color: modelData === "Apply" && available ? root.theme.selected : root.theme.elevated
                    opacity: available ? 1 : 0.45
                    Text { anchors.centerIn: parent; text: action.modelData; font.family: root.theme.monoFamily; font.pixelSize: 12; color: action.modelData === "Apply" && action.available ? root.theme.selectedForeground : root.theme.foreground }
                    MouseArea { anchors.fill: parent; enabled: action.available; cursorShape: Qt.PointingHandCursor; onClicked: if (action.modelData === "Apply") root.theme.applyScheme(root.draftKey); else root.draftKey = root.theme.schemeKey }
                }
            }
        }
        Text {
            anchors { left: parent.left; leftMargin: 12; right: controls.left; rightMargin: 8; verticalCenter: controls.verticalCenter }
            text: root.theme.storageError || (root.theme.applying ? "Applying…" : "Colors & wallpaper")
            color: root.theme.muted; font.family: root.theme.monoFamily; font.pixelSize: 10; elide: Text.ElideRight
        }
    }
}
