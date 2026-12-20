import QtQuick
import QtQuick.Effects
import Quickshell
Rectangle {
    id: root
    required property var theme
    required property date today
    property string uptime: "—"
    property url photoSource: ""
    property bool preferPhoto: true
    function refreshPhoto() {
        personalPhoto.source = ""
        personalPhoto.source = root.photoSource
    }

    onVisibleChanged: {
        if (visible)
            refreshPhoto()
    }
    readonly property bool photoAvailable: personalPhoto.status === Image.Ready
    readonly property bool showingPhoto: preferPhoto && photoAvailable
    property int month: today.getMonth()
    property int year: today.getFullYear()
    readonly property int offset: (new Date(year, month, 1).getDay() + 6) % 7
    function reset() { month = today.getMonth(); year = today.getFullYear() }
    function step(delta) { const d = new Date(year, month + delta, 1); year = d.getFullYear(); month = d.getMonth() }
    radius: theme.radius; color: theme.surface
    component Label: Text { color: root.theme.foreground; font.family: root.theme.monoFamily; font.pixelSize: 11 }
    Column {
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 10 }
        id: header
        spacing: 3
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(root.today, "HH:mm"); font.pixelSize: 30 }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.locale("en_US").toString(root.today, "dddd, dd MMMM"); color: root.theme.secondary }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: "Uptime: " + root.uptime; color: root.theme.muted; topPadding: 2 }
        Rectangle { width: parent.width; height: 1; color: root.theme.border }
    }

    Row {
        id: viewControls
        anchors {
            top: header.bottom
            topMargin: 5
            right: parent.right
            rightMargin: 10
        }
        height: 22
        spacing: 4

        Repeater {
            model: [
                { photo: true, glyph: "󰋩" },
                { photo: false, glyph: "󰃭" }
            ]

            delegate: Rectangle {
                required property var modelData
                readonly property bool selected:
                    modelData.photo === root.showingPhoto
                readonly property bool available:
                    !modelData.photo || root.photoAvailable

                width: 26
                height: 22
                radius: 5
                color: selected || switchMouse.containsMouse
                    ? root.theme.elevated : "transparent"
                opacity: available ? 1 : 0.35

                Label {
                    anchors.centerIn: parent
                    text: modelData.glyph
                    font.pixelSize: 14
                    color: parent.selected
                        ? root.theme.foreground : root.theme.muted
                }

                MouseArea {
                    id: switchMouse
                    anchors.fill: parent
                    enabled: parent.available
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.preferPhoto = modelData.photo
                }
            }
        }
    }

    Rectangle {
        id: photoMask
        width: personalPhoto.width
        height: personalPhoto.height
        radius: root.theme.radius
        color: "white"
        visible: false
        layer.enabled: root.showingPhoto
        antialiasing: true
    }

    Image {
        id: personalPhoto
        anchors { top: viewControls.bottom; topMargin: 5; left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 10; rightMargin: 10; bottomMargin: 10 }
        source: root.photoSource
        asynchronous: true
        cache: false
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: Math.max(1, Math.round(width * 2))
        sourceSize.height: Math.max(1, Math.round(height * 2))
        clip: true
        visible: root.showingPhoto

        layer.enabled: root.showingPhoto
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: photoMask
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: Quickshell.execDetached([
                "xdg-open",
                Quickshell.env("HOME") +
                    "/.local/share/graphite/personal"
            ])
        }
    }
    Column {
        anchors { top: viewControls.bottom; topMargin: 2; left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 10 }
        spacing: 4
        visible: !root.showingPhoto
        Item {
            width: parent.width; height: 25
            Label { anchors.centerIn: parent; text: Qt.locale("en_US").toString(new Date(root.year,root.month,1), "MMMM yyyy") }
            Repeater {
                model: [-1,1]
                delegate: Item {
                    required property int modelData
                    width: 28; height: 25; x: modelData < 0 ? 0 : parent.width-width
                    Label { anchors.centerIn: parent; text: modelData < 0 ? "‹" : "›"; font.pixelSize: 19; color: arrow.containsMouse ? root.theme.foreground : root.theme.muted }
                    MouseArea { id: arrow; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.step(modelData) }
                }
            }
        }
        Grid {
            width: 222; anchors.horizontalCenter: parent.horizontalCenter; columns: 7; columnSpacing: 2; rowSpacing: 0
            Repeater {
                model: ["Mo","Tu","We","Th","Fr","Sa","Su"]
                delegate: Label { required property string modelData; width: 30; height: 18; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData; color: root.theme.muted }
            }
            Repeater {
                model: 42
                delegate: Rectangle {
                    required property int index
                    readonly property date day: new Date(root.year,root.month,index-root.offset+1)
                    readonly property bool current: day.getFullYear() === root.today.getFullYear() && day.getMonth() === root.today.getMonth() && day.getDate() === root.today.getDate()
                    width: 30; height: 19; color: "transparent"
                    Rectangle { anchors.centerIn: parent; width: 20; height: 19; radius: 5; color: parent.current ? root.theme.selected : "transparent" }
                    Label { anchors.centerIn: parent; text: parent.day.getDate(); color: parent.current ? root.theme.selectedForeground : parent.day.getMonth() === root.month ? root.theme.foreground : root.theme.subtle }
                }
            }
        }
    }
}
